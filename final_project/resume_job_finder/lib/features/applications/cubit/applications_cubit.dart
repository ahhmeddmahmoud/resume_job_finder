import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/localization/app_strings.dart';
import '../../../core/storage/local_storage_service.dart';
import '../../resume_matching/models/resume_analysis_model.dart';
import '../data/applications_repository.dart';
import '../models/job_application_model.dart';

enum ApplicationsStateStatus {
  initial,
  loading,
  loaded,
  submitting,
  submitted,
  alreadyApplied,
  error
}

class ApplicationsState extends Equatable {
  const ApplicationsState({
    this.status = ApplicationsStateStatus.initial,
    this.applications = const [],
    this.selectedFilter,
    this.lastSubmitted,
    this.errorMessage,
  });

  final ApplicationsStateStatus status;
  final List<JobApplicationModel> applications;
  final ApplicationStatus? selectedFilter;
  final JobApplicationModel? lastSubmitted;
  final String? errorMessage;

  List<JobApplicationModel> get filteredApplications {
    if (selectedFilter == null) return applications;
    return applications.where((a) => a.status == selectedFilter).toList();
  }

  bool hasAppliedTo(JobMatchModel job) => applications.any((application) {
        if (job.id != null && application.jobId == job.id) return true;
        return application.jobTitle == job.title &&
            application.companyType == job.companyType &&
            application.location == job.location &&
            application.workType == job.workType;
      });

  ApplicationsState copyWith({
    ApplicationsStateStatus? status,
    List<JobApplicationModel>? applications,
    ApplicationStatus? selectedFilter,
    bool clearFilter = false,
    JobApplicationModel? lastSubmitted,
    String? errorMessage,
    bool clearErrorMessage = false,
  }) {
    return ApplicationsState(
      status: status ?? this.status,
      applications: applications ?? this.applications,
      selectedFilter:
          clearFilter ? null : (selectedFilter ?? this.selectedFilter),
      lastSubmitted: lastSubmitted ?? this.lastSubmitted,
      errorMessage:
          clearErrorMessage ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [
        status,
        applications,
        selectedFilter,
        lastSubmitted,
        errorMessage,
      ];
}

class ApplicationsCubit extends Cubit<ApplicationsState> {
  ApplicationsCubit(this._repository, this._firebaseAuth, this._storage)
      : super(const ApplicationsState()) {
    _activeUid = _firebaseAuth.currentUser?.uid;
    _authSubscription = _firebaseAuth.authStateChanges().listen(_onAuthChanged);
  }

  final ApplicationsRepository _repository;
  final FirebaseAuth _firebaseAuth;
  final LocalStorageService _storage;
  StreamSubscription<User?>? _authSubscription;
  String? _activeUid;

  void _onAuthChanged(User? user) {
    final uid = user?.uid;
    if (uid == _activeUid) return;
    _activeUid = uid;
    if (uid == null) {
      emit(const ApplicationsState(status: ApplicationsStateStatus.loaded));
      return;
    }
    emit(const ApplicationsState(status: ApplicationsStateStatus.loading));
    unawaited(loadApplications());
  }

  Future<void> loadApplications() async {
    final uid = _firebaseAuth.currentUser?.uid;
    if (uid == null) {
      if (!isClosed) {
        emit(const ApplicationsState(status: ApplicationsStateStatus.loaded));
      }
      return;
    }
    _activeUid = uid;
    emit(
      state.copyWith(
        status: ApplicationsStateStatus.loading,
        errorMessage: null,
        clearErrorMessage: true,
      ),
    );
    try {
      final list = await _repository.getApplications();
      if (isClosed || _firebaseAuth.currentUser?.uid != uid) return;
      emit(
        state.copyWith(
          status: ApplicationsStateStatus.loaded,
          applications: list,
        ),
      );
    } catch (_) {
      if (isClosed || _firebaseAuth.currentUser?.uid != uid) return;
      emit(
        state.copyWith(
          status: ApplicationsStateStatus.error,
          errorMessage: AppStrings.forLocaleCode(_storage.localeCode).tr(
            'تعذر تحميل طلبات التوظيف.',
            'Could not load applications.',
          ),
        ),
      );
    }
  }

  void setFilter(ApplicationStatus? filter) {
    emit(
      state.copyWith(
        selectedFilter: filter,
        clearFilter: filter == null,
      ),
    );
  }

  Future<void> updateStatus(
    JobApplicationModel application,
    ApplicationStatus status,
  ) async {
    final uid = _firebaseAuth.currentUser?.uid;
    if (uid == null) return;
    if (state.status == ApplicationsStateStatus.error) {
      emit(state.copyWith(
        status: ApplicationsStateStatus.loaded,
        clearErrorMessage: true,
      ));
    }
    try {
      await _repository.updateStatus(application.id, status);
      if (isClosed || _firebaseAuth.currentUser?.uid != uid) return;
      final updated = state.applications
          .map((item) =>
              item.id == application.id ? item.copyWith(status: status) : item)
          .toList();
      emit(state.copyWith(
        status: ApplicationsStateStatus.loaded,
        applications: updated,
        clearErrorMessage: true,
      ));
    } catch (_) {
      if (isClosed || _firebaseAuth.currentUser?.uid != uid) return;
      emit(state.copyWith(
        status: ApplicationsStateStatus.error,
        errorMessage: AppStrings.forLocaleCode(_storage.localeCode).tr(
          'تعذر تحديث حالة الطلب.',
          'Could not update application status.',
        ),
      ));
    }
  }

  Future<JobApplicationModel?> applyToJob(JobMatchModel job) async {
    final uid = _firebaseAuth.currentUser?.uid;
    if (uid == null) return null;
    emit(
      state.copyWith(
        status: ApplicationsStateStatus.submitting,
        errorMessage: null,
        clearErrorMessage: true,
      ),
    );
    try {
      final result = await _repository.submitApplication(job);
      if (isClosed || _firebaseAuth.currentUser?.uid != uid) return null;
      final created = result.application;
      final updated = state.applications.any((item) => item.id == created.id)
          ? state.applications
          : [created, ...state.applications];
      emit(
        state.copyWith(
          status: result.alreadyApplied
              ? ApplicationsStateStatus.alreadyApplied
              : ApplicationsStateStatus.submitted,
          applications: updated,
          lastSubmitted: created,
        ),
      );
      return created;
    } catch (_) {
      if (isClosed || _firebaseAuth.currentUser?.uid != uid) return null;
      emit(
        state.copyWith(
          status: ApplicationsStateStatus.error,
          errorMessage: AppStrings.forLocaleCode(_storage.localeCode).tr(
            'تعذر إرسال طلب التوظيف. حاول مرة أخرى.',
            'Could not record the application. Please try again.',
          ),
        ),
      );
      return null;
    }
  }

  @override
  Future<void> close() async {
    await _authSubscription?.cancel();
    await super.close();
  }
}
