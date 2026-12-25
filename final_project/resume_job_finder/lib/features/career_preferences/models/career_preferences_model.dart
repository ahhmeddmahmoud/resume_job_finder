import 'package:equatable/equatable.dart';

import 'career_fields.dart';

class CareerPreferencesModel extends Equatable {
  const CareerPreferencesModel({
    required this.track,
    this.jobTitle = '',
    required this.experienceLevel,
    required this.experienceYears,
    required this.workType,
    required this.preferredCity,
  });

  /// The field, as named in [careerFields].
  final String track;

  /// The job the person wants. Empty means the one that suits the CV.
  final String jobTitle;
  final String experienceLevel;
  final int experienceYears;
  final String workType;
  final String preferredCity;

  Map<String, dynamic> toJson() {
    return {
      'track': track,
      'jobTitle': jobTitle,
      'experienceLevel': experienceLevel,
      'experienceYears': experienceYears,
      'workType': workType,
      'preferredCity': preferredCity,
    };
  }

  factory CareerPreferencesModel.fromJson(Map<String, dynamic> json) {
    return CareerPreferencesModel(
      track: currentCareerField(json['track'] as String? ?? ''),
      jobTitle: (json['jobTitle'] as String?)?.trim() ?? '',
      experienceLevel: json['experienceLevel'] as String? ?? 'Junior',
      experienceYears: json['experienceYears'] as int? ?? 1,
      workType: json['workType'] as String? ?? 'Full-time',
      preferredCity: json['preferredCity'] as String? ?? 'Cairo',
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
      ];
}
