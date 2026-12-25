import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../resume_matching/models/resume_analysis_model.dart';
import '../models/job_application_model.dart';

/// Persists job applications under `users/{uid}/applications`.
class ApplicationsRepository {
  ApplicationsRepository({
    required FirebaseAuth firebaseAuth,
    required FirebaseFirestore firestore,
  })  : _firebaseAuth = firebaseAuth,
        _firestore = firestore;

  final FirebaseAuth _firebaseAuth;
  final FirebaseFirestore _firestore;

  String? get _uid => _firebaseAuth.currentUser?.uid;

  CollectionReference<Map<String, dynamic>>? get _appsRef {
    final uid = _uid;
    if (uid == null) return null;
    return _firestore.collection('users').doc(uid).collection('applications');
  }

  Future<List<JobApplicationModel>> getApplications() async {
    final ref = _appsRef;
    if (ref == null) return const [];
    final snapshot = await ref
        .orderBy('appliedAt', descending: true)
        .get()
        .timeout(const Duration(seconds: 8));
    return snapshot.docs
        .map((doc) => JobApplicationModel.fromMap(doc.data(), id: doc.id))
        .toList();
  }

  Future<void> updateStatus(
      String applicationId, ApplicationStatus status) async {
    final ref = _appsRef;
    if (ref == null) throw StateError('يجب تسجيل الدخول لتحديث الطلب.');
    await ref
        .doc(applicationId)
        .update({'status': status.name}).timeout(const Duration(seconds: 8));
  }

  String applicationDocId(JobMatchModel job) {
    final externalId = job.id?.trim();
    final raw = externalId != null && externalId.isNotEmpty
        ? externalId
        : '${job.title}_${job.location}_${job.workType}';
    return Uri.encodeComponent(raw.trim());
  }

  Future<({JobApplicationModel application, bool alreadyApplied})>
      submitApplication(JobMatchModel job) async {
    final uid = _uid;
    final ref = _appsRef;
    if (uid == null || ref == null) {
      throw StateError('يجب تسجيل الدخول للتقديم على الوظيفة.');
    }

    final existing = await _findExisting(ref, job);
    if (existing != null) {
      return (application: existing, alreadyApplied: true);
    }

    final now = DateTime.now();
    final docRef = ref.doc(applicationDocId(job));
    final data = {
      if (job.id != null) 'jobId': job.id,
      'title': job.title,
      'company': job.companyType,
      'jobTitle': job.title,
      'companyType': job.companyType,
      'location': job.location,
      'workType': job.workType,
      'matchPercentage': job.matchPercentage ?? 0,
      if (job.applyUrl != null) 'applyUrl': job.applyUrl,
      'status': ApplicationStatus.applied.name,
      'appliedAt': FieldValue.serverTimestamp(),
    };

    final alreadyApplied =
        await _firestore.runTransaction<bool>((transaction) async {
      final snapshot = await transaction.get(docRef);
      if (snapshot.exists) return true;
      transaction.set(docRef, data);
      return false;
    }).timeout(const Duration(seconds: 12));

    if (alreadyApplied) {
      final snapshot = await docRef.get();
      return (
        application:
            JobApplicationModel.fromMap(snapshot.data()!, id: snapshot.id),
        alreadyApplied: true,
      );
    }

    return (
      application: JobApplicationModel(
        id: docRef.id,
        jobTitle: job.title,
        companyType: job.companyType,
        location: job.location,
        workType: job.workType,
        matchPercentage: job.matchPercentage ?? 0,
        status: ApplicationStatus.applied,
        appliedAt: now,
        applyUrl: job.applyUrl,
        jobId: job.id,
      ),
      alreadyApplied: false,
    );
  }

  Future<JobApplicationModel?> _findExisting(
    CollectionReference<Map<String, dynamic>> ref,
    JobMatchModel job,
  ) async {
    final deterministic = await ref.doc(applicationDocId(job)).get();
    if (deterministic.exists && deterministic.data() != null) {
      return JobApplicationModel.fromMap(
        deterministic.data()!,
        id: deterministic.id,
      );
    }

    final snapshot = await ref.get();
    for (final doc in snapshot.docs) {
      final data = doc.data();
      final sameExternalId = job.id != null && data['jobId'] == job.id;
      final sameLegacyIdentity =
          (data['jobTitle'] ?? data['title']) == job.title &&
              (data['companyType'] ?? data['company']) == job.companyType &&
              data['location'] == job.location &&
              data['workType'] == job.workType;
      if (sameExternalId || sameLegacyIdentity) {
        return JobApplicationModel.fromMap(data, id: doc.id);
      }
    }
    return null;
  }
}
