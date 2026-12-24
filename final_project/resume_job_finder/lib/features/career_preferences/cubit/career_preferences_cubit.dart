import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/storage/local_storage_service.dart';
import '../../../core/localization/app_strings.dart';
import '../../auth/data/auth_repository.dart';
import '../models/career_preferences_model.dart';
import 'career_preferences_state.dart';

/// Manages user's career preferences selection and Firestore + local persistence.
class CareerPreferencesCubit extends Cubit<CareerPreferencesState> {
  CareerPreferencesCubit(
    this._storage, {
    AuthRepository? authRepository,
  })  : _authRepository = authRepository,
        super(const CareerPreferencesState()) {
    loadSavedPreferences();
  }

  final LocalStorageService _storage;
  final AuthRepository? _authRepository;

  static const List<String> tracks = [
    'Flutter',
    'Frontend',
    'Backend',
    'Full-stack',
    'Data / AI',
    'Mobile',
  ];

  static const List<String> experienceLevels = [
    'مبتدئ',
    'متوسط',
    'متقدم',
  ];

  static const List<String> workTypes = [
    'عن بعد',
    'في المكتب',
    'هجين',
  ];

  static const List<String> cities = [
    'القاهرة',
    'الإسكندرية',
    'الجيزة',
    'المنصورة',
    'الرياض',
    'دبي',
  ];

  void loadSavedPreferences() {
    final json = _storage.getCareerPreferencesJson();
    if (json == null) return;
    final model = CareerPreferencesModel.fromJson(json);
    emit(
      state.copyWith(
        track: model.track,
        experienceLevel: model.experienceLevel,
        experienceYears: model.experienceYears,
        workType: model.workType,
        preferredCity: model.preferredCity,
        status: CareerPreferencesStatus.initial,
      ),
    );
  }

  void selectTrack(String track) {
    emit(state.copyWith(track: track, status: CareerPreferencesStatus.initial));
  }

  void selectExperienceLevel(String level) {
    emit(
      state.copyWith(
        experienceLevel: level,
        status: CareerPreferencesStatus.initial,
      ),
    );
  }

  void incrementYears() {
    if (state.experienceYears >= 25) return;
    emit(
      state.copyWith(
        experienceYears: state.experienceYears + 1,
        status: CareerPreferencesStatus.initial,
      ),
    );
  }

  void decrementYears() {
    if (state.experienceYears <= 0) return;
    emit(
      state.copyWith(
        experienceYears: state.experienceYears - 1,
        status: CareerPreferencesStatus.initial,
      ),
    );
  }

  void selectWorkType(String workType) {
    emit(
      state.copyWith(
        workType: workType,
        status: CareerPreferencesStatus.initial,
      ),
    );
  }

  void selectCity(String city) {
    emit(
      state.copyWith(
        preferredCity: city,
        status: CareerPreferencesStatus.initial,
      ),
    );
  }

  Future<void> savePreferences({required String validationError}) async {
    if (state.track.isEmpty ||
        state.experienceLevel.isEmpty ||
        state.workType.isEmpty ||
        state.preferredCity.isEmpty) {
      emit(
        state.copyWith(
          status: CareerPreferencesStatus.error,
          errorMessage: validationError,
        ),
      );
      return;
    }

    emit(
      state.copyWith(
        status: CareerPreferencesStatus.loading,
        errorMessage: null,
        clearErrorMessage: true,
      ),
    );

    final model = CareerPreferencesModel(
      track: state.track,
      experienceLevel: state.experienceLevel,
      experienceYears: state.experienceYears,
      workType: state.workType,
      preferredCity: state.preferredCity,
    );

    try {
      final currentUser = _authRepository?.currentUser;
      if (currentUser != null) {
        try {
          await _authRepository!.saveCareerPreferences(
            uid: currentUser.uid,
            preferences: model,
          );
        } on FirebaseException catch (e) {
          if (!AuthRepository.canContinueLocally(e)) rethrow;
          // Link the local preferences to this account for the next launch.
          await _storage.saveUserSession(
            name: currentUser.displayName ?? _storage.userName ?? 'DEPI User',
            email: currentUser.email ?? '',
            uid: currentUser.uid,
          );
        }
        if (_authRepository!.currentUser?.uid != currentUser.uid) return;
      }

      final ok = await _storage.saveCareerPreferencesJson(model.toJson());
      if (isClosed) return;

      if (!ok) {
        emit(
          state.copyWith(
            status: CareerPreferencesStatus.error,
            errorMessage: validationError,
          ),
        );
        return;
      }

      emit(state.copyWith(status: CareerPreferencesStatus.saved));
    } on FirebaseException {
      if (isClosed) return;
      emit(
        state.copyWith(
          status: CareerPreferencesStatus.error,
          errorMessage: AppStrings.forLocaleCode(_storage.localeCode).tr(
            'تعذر حفظ التفضيلات في السحابة، تحقق من اتصال الإنترنت.',
            'Could not save preferences to the cloud. Check your connection.',
          ),
        ),
      );
    } catch (_) {
      if (isClosed) return;
      emit(
        state.copyWith(
          status: CareerPreferencesStatus.error,
          errorMessage: AppStrings.forLocaleCode(_storage.localeCode).tr(
            'حدث خطأ أثناء حفظ التفضيلات، حاول مرة أخرى.',
            'Could not save preferences. Please try again.',
          ),
        ),
      );
    }
  }
}
