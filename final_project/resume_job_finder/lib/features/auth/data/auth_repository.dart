import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../../core/storage/local_storage_service.dart';
import '../../career_preferences/models/career_preferences_model.dart';
import '../../profile_photo/data/profile_photo_local_data_source.dart';
import '../models/user_model.dart';

/// Repository encapsulating Firebase Auth, Google Sign-In, and Cloud Firestore
/// user profile & career preferences persistence.
class AuthRepository {
  AuthRepository({
    required FirebaseAuth firebaseAuth,
    required FirebaseFirestore firestore,
    required GoogleSignIn googleSignIn,
    required LocalStorageService storage,
    required ProfilePhotoLocalDataSource profilePhotoDataSource,
  })  : _firebaseAuth = firebaseAuth,
        _firestore = firestore,
        _googleSignIn = googleSignIn,
        _storage = storage,
        _profilePhotoDataSource = profilePhotoDataSource;

  final FirebaseAuth _firebaseAuth;
  final FirebaseFirestore _firestore;
  final GoogleSignIn _googleSignIn;
  final LocalStorageService _storage;
  final ProfilePhotoLocalDataSource _profilePhotoDataSource;

  CollectionReference<Map<String, dynamic>> get _usersRef =>
      _firestore.collection('users');

  User? get currentUser => _firebaseAuth.currentUser;

  Stream<User?> get authStateChanges => _firebaseAuth.authStateChanges();

  /// Debug builds only: when Firestore rules reject the request, testing can
  /// continue with local data. Release builds always report the failure.
  static bool canContinueLocally(FirebaseException error) {
    debugPrint('Firestore error: ${error.code} - ${error.message}');
    return kDebugMode && error.code == 'permission-denied';
  }

  Future<UserModel> signUpWithEmail({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final normalizedName = fullName.trim();
    final normalizedEmail = email.trim();

    final credential = await _firebaseAuth.createUserWithEmailAndPassword(
      email: normalizedEmail,
      password: password,
    );

    final user = credential.user;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'user-creation-failed',
        message: 'تعذّر إنشاء الحساب.',
      );
    }

    try {
      await user.updateDisplayName(normalizedName);
      await user.reload();
      await _usersRef.doc(user.uid).set({
        'uid': user.uid,
        'fullName': normalizedName,
        'email': normalizedEmail,
        'createdAt': FieldValue.serverTimestamp(),
        'preferencesCompleted': false,
      });
    } catch (error) {
      final keepAccount =
          error is FirebaseException && canContinueLocally(error);
      if (!keepAccount) {
        try {
          await _usersRef.doc(user.uid).delete();
        } catch (_) {}
        try {
          await user.delete();
        } catch (_) {}
        rethrow;
      }
    }

    return UserModel(
      uid: user.uid,
      name: normalizedName,
      email: normalizedEmail,
      preferencesCompleted: false,
      createdAt: DateTime.now(),
    );
  }

  Future<UserModel> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim();
    final credential = await _firebaseAuth.signInWithEmailAndPassword(
      email: normalizedEmail,
      password: password,
    );

    final user = credential.user;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'user-not-found',
        message: 'تعذّر تسجيل الدخول.',
      );
    }

    try {
      return await _ensureUserDocument(user);
    } catch (_) {
      return _fallbackUser(user);
    }
  }

  /// Signs in using Google. Returns `null` if the user cancels the picker.
  Future<UserModel?> signInWithGoogle() async {
    final googleUser = await _googleSignIn.signIn();
    if (googleUser == null) return null;

    final googleAuth = await googleUser.authentication;
    final credential = GoogleAuthProvider.credential(
      accessToken: googleAuth.accessToken,
      idToken: googleAuth.idToken,
    );

    final userCredential = await _firebaseAuth.signInWithCredential(credential);
    final user = userCredential.user;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'google-sign-in-failed',
        message: 'تعذّر تسجيل الدخول عبر Google.',
      );
    }

    try {
      return await _ensureUserDocument(
        user,
        fallbackName: googleUser.displayName,
        fallbackEmail: googleUser.email,
      );
    } catch (_) {
      return _fallbackUser(
        user,
        fallbackName: googleUser.displayName,
        fallbackEmail: googleUser.email,
      );
    }
  }

  Future<void> sendPasswordResetEmail(String email) async {
    await _firebaseAuth.sendPasswordResetEmail(email: email.trim());
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final user = _firebaseAuth.currentUser;
    if (user == null || user.email == null) {
      throw FirebaseAuthException(code: 'user-not-found');
    }
    if (!user.providerData
        .any((info) => info.providerId == EmailAuthProvider.PROVIDER_ID)) {
      throw FirebaseAuthException(code: 'password-change-not-supported');
    }
    await user.reauthenticateWithCredential(
      EmailAuthProvider.credential(
        email: user.email!,
        password: currentPassword,
      ),
    );
    await user.updatePassword(newPassword);
  }

  Future<UserModel?> getUserProfile(String uid) async {
    final doc =
        await _usersRef.doc(uid).get().timeout(const Duration(seconds: 8));
    final data = doc.data();
    if (!doc.exists || data == null) return null;
    return UserModel.fromMap(data, uid: uid);
  }

  Future<bool> isPreferencesCompleted(String uid) async {
    final doc =
        await _usersRef.doc(uid).get().timeout(const Duration(seconds: 8));
    final data = doc.data();
    if (!doc.exists || data == null) return false;
    return (data['preferencesCompleted'] as bool?) ?? false;
  }

  Future<void> saveCareerPreferences({
    required String uid,
    required CareerPreferencesModel preferences,
  }) async {
    await _usersRef.doc(uid).set(
      {
        'preferencesCompleted': true,
        'careerPreferences': preferences.toJson(),
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    ).timeout(const Duration(seconds: 10));
  }

  Future<void> signOut() async {
    try {
      await _googleSignIn.signOut();
    } catch (_) {
      // Ignore if user was not signed in via Google.
    }
    await _firebaseAuth.signOut();
  }

  Future<void> deleteAccount({String? password}) async {
    final user = _firebaseAuth.currentUser;
    if (user == null) return;

    final providers = user.providerData.map((info) => info.providerId).toSet();
    if (providers.contains(EmailAuthProvider.PROVIDER_ID)) {
      final email = user.email;
      if (email == null || password == null || password.isEmpty) {
        throw FirebaseAuthException(code: 'reauthentication-required');
      }
      await user.reauthenticateWithCredential(
        EmailAuthProvider.credential(email: email, password: password),
      );
    } else if (providers.contains('google.com')) {
      final googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        throw FirebaseAuthException(code: 'reauthentication-cancelled');
      }
      final googleAuth = await googleUser.authentication;
      await user.reauthenticateWithCredential(
        GoogleAuthProvider.credential(
          accessToken: googleAuth.accessToken,
          idToken: googleAuth.idToken,
        ),
      );
    } else {
      throw FirebaseAuthException(code: 'reauthentication-required');
    }

    final userRef = _usersRef.doc(user.uid);
    await _deleteSubcollectionInBatches(userRef.collection('saved_jobs'));
    await _deleteSubcollectionInBatches(userRef.collection('applications'));
    await userRef.delete();
    await user.delete();

    try {
      await _profilePhotoDataSource.removePhoto(user.uid);
    } catch (_) {
      // Account removal must still finish if local file cleanup fails.
    }
    await _storage.clearUserSession();
  }

  Future<void> _deleteSubcollectionInBatches(
    CollectionReference<Map<String, dynamic>> collection,
  ) async {
    const batchSize = 400;
    while (true) {
      final snapshot = await collection.limit(batchSize).get();
      if (snapshot.docs.isEmpty) return;
      final batch = _firestore.batch();
      for (final document in snapshot.docs) {
        batch.delete(document.reference);
      }
      await batch.commit();
      if (snapshot.docs.length < batchSize) return;
    }
  }

  Future<UserModel> _ensureUserDocument(
    User user, {
    String? fallbackName,
    String? fallbackEmail,
  }) async {
    final docRef = _usersRef.doc(user.uid);
    final doc = await docRef.get().timeout(const Duration(seconds: 8));
    final existingData = doc.data();

    if (doc.exists && existingData != null) {
      return UserModel.fromMap(existingData, uid: user.uid);
    }

    final email = user.email ?? fallbackEmail ?? '';
    final displayName = (user.displayName?.trim().isNotEmpty ?? false)
        ? user.displayName!.trim()
        : (fallbackName?.trim().isNotEmpty ?? false)
            ? fallbackName!.trim()
            : (email.contains('@') ? email.split('@').first : 'DEPI User');

    await docRef.set({
      'uid': user.uid,
      'fullName': displayName,
      'email': email,
      'createdAt': FieldValue.serverTimestamp(),
      'preferencesCompleted': false,
    });

    return UserModel(
      uid: user.uid,
      name: displayName,
      email: email,
      preferencesCompleted: false,
      createdAt: DateTime.now(),
    );
  }

  UserModel _fallbackUser(
    User user, {
    String? fallbackName,
    String? fallbackEmail,
  }) {
    final email = user.email ?? fallbackEmail ?? '';
    final name = (user.displayName?.trim().isNotEmpty ?? false)
        ? user.displayName!.trim()
        : (fallbackName?.trim().isNotEmpty ?? false)
            ? fallbackName!.trim()
            : (email.contains('@') ? email.split('@').first : 'DEPI User');
    return UserModel(
      uid: user.uid,
      name: name,
      email: email,
      preferencesCompleted: false,
      createdAt: DateTime.now(),
    );
  }

  /// Maps [FirebaseAuthException] codes to clear Arabic messages.
  static String mapFirebaseAuthError(
    FirebaseAuthException e, {
    required bool isArabic,
  }) {
    String tr(String ar, String en) => isArabic ? ar : en;
    switch (e.code) {
      case 'user-not-found':
        return tr('لا يوجد حساب مسجل بهذا البريد الإلكتروني.',
            'No account exists for this email address.');
      case 'wrong-password':
        return tr('كلمة المرور غير صحيحة.', 'The password is incorrect.');
      case 'invalid-credential':
        return tr('البريد الإلكتروني أو كلمة المرور غير صحيحة.',
            'The email or password is incorrect.');
      case 'invalid-email':
        return tr('صيغة البريد الإلكتروني غير صحيحة.',
            'The email address is invalid.');
      case 'email-already-in-use':
        return tr('هذا البريد الإلكتروني مستخدم بالفعل.',
            'This email address is already in use.');
      case 'weak-password':
        return tr('كلمة المرور ضعيفة، يجب أن تكون 6 أحرف على الأقل.',
            'The password must contain at least 6 characters.');
      case 'user-disabled':
        return tr('تم تعطيل هذا الحساب. يرجى التواصل مع الدعم.',
            'This account is disabled. Contact support.');
      case 'too-many-requests':
        return tr('تم تجاوز عدد المحاولات المسموح به مؤقتًا. حاول لاحقًا.',
            'Too many attempts. Please try again later.');
      case 'network-request-failed':
        return tr('تعذر الاتصال بالشبكة. تحقق من اتصال الإنترنت.',
            'Network error. Check your internet connection.');
      case 'operation-not-allowed':
        return tr('طريقة تسجيل الدخول هذه غير مفعلة حاليًا.',
            'This sign-in method is not enabled.');
      case 'requires-recent-login':
        return tr('يرجى إعادة تسجيل الدخول لإتمام هذا الإجراء.',
            'Sign in again to complete this action.');
      case 'reauthentication-required':
        return tr('أعد تسجيل الدخول لإثبات هويتك قبل حذف الحساب.',
            'Sign in again to verify your identity before deleting the account.');
      case 'reauthentication-cancelled':
        return tr('تم إلغاء التحقق عبر Google.',
            'Google verification was cancelled.');
      case 'password-change-not-supported':
        return tr('هذا الحساب لا يستخدم كلمة مرور للبريد الإلكتروني.',
            'This account does not use an email password.');
      case 'account-exists-with-different-credential':
        return tr('يوجد حساب مرتبط بهذا البريد بطريقة تسجيل دخول أخرى.',
            'An account already exists with a different sign-in method.');
      default:
        return tr('حدث خطأ أثناء المصادقة (${e.code}). حاول مرة أخرى.',
            'Authentication failed (${e.code}). Please try again.');
    }
  }
}
