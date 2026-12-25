import 'package:equatable/equatable.dart';

enum CareerPreferencesStatus { initial, loading, saved, error }

class CareerPreferencesState extends Equatable {
  const CareerPreferencesState({
    this.track = '',
    this.jobTitle = '',
    this.experienceLevel = 'مبتدئ',
    this.experienceYears = 1,
    this.workType = 'عن بعد',
    this.preferredCity = 'القاهرة',
    this.status = CareerPreferencesStatus.initial,
    this.errorMessage,
  });

  final String track;
  final String jobTitle;
  final String experienceLevel;
  final int experienceYears;
  final String workType;
  final String preferredCity;
  final CareerPreferencesStatus status;
  final String? errorMessage;

  bool get isLoading => status == CareerPreferencesStatus.loading;

  CareerPreferencesState copyWith({
    String? track,
    String? jobTitle,
    String? experienceLevel,
    int? experienceYears,
    String? workType,
    String? preferredCity,
    CareerPreferencesStatus? status,
    String? errorMessage,
    bool clearErrorMessage = false,
  }) {
    return CareerPreferencesState(
      track: track ?? this.track,
      jobTitle: jobTitle ?? this.jobTitle,
      experienceLevel: experienceLevel ?? this.experienceLevel,
      experienceYears: experienceYears ?? this.experienceYears,
      workType: workType ?? this.workType,
      preferredCity: preferredCity ?? this.preferredCity,
      status: status ?? this.status,
      errorMessage:
          clearErrorMessage ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [
        track,
        jobTitle,
        experienceLevel,
        experienceYears,
        workType,
        preferredCity,
        status,
        errorMessage,
      ];
}
