import '../../../core/network/backend_client.dart';
import '../../career_preferences/models/career_preferences_model.dart';
import '../models/resume_analysis_model.dart';

/// Asks the JobMatch server to analyse a CV from any field.
class ResumeAnalysisService {
  const ResumeAnalysisService(this._backend);

  /// The server reads no more than this.
  static const int _maxCharacters = 30000;

  final BackendClient _backend;

  /// Throws a [BackendException] when the CV cannot be analysed.
  Future<ResumeAnalysisModel> analyzeResume({
    required String fileName,
    required String resumeText,
    required String languageCode,
    CareerPreferencesModel? preferences,
  }) async {
    final field = [preferences?.track, preferences?.jobTitle]
        .whereType<String>()
        .where((value) => value.isNotEmpty)
        .join(' - ');
    final answer = await _backend.post('/v1/analyze', {
      'resumeText': resumeText.length > _maxCharacters
          ? resumeText.substring(0, _maxCharacters)
          : resumeText,
      'language': languageCode,
      if (field.isNotEmpty) 'field': field,
      if (preferences != null) ...{
        'experienceLevel': preferences.experienceLevel,
        'experienceYears': preferences.experienceYears,
      },
    });

    // Without a score there is nothing honest to show as the result.
    if (answer['matchPercentage'] is! num) {
      throw const BackendException('ai_unavailable');
    }
    return ResumeAnalysisModel.fromJson(
      {...answer, 'analyzedAt': DateTime.now().toIso8601String()},
      fileName: fileName,
    );
  }
}
