import 'dart:math' as math;

import '../../../core/network/backend_client.dart';
import '../../career_preferences/models/career_preferences_model.dart';
import '../../resume_matching/models/resume_analysis_model.dart';

/// Finds real jobs through the JobMatch server, best match first.
class JobSearchRepository {
  const JobSearchRepository(this._backend);

  final BackendClient _backend;

  /// Throws a [BackendException] when the search fails. An empty list means
  /// that there are no such jobs now.
  Future<List<JobMatchModel>> fetchJobs({
    required ResumeAnalysisModel analysis,
    required CareerPreferencesModel? preferences,
  }) async {
    final wantedTitle = preferences?.jobTitle ?? '';
    final answer = await _backend.post('/v1/jobs', {
      // The job that the person asked for wins over the one in the CV.
      'title': wantedTitle.isNotEmpty ? wantedTitle : analysis.bestJobTitle,
      'profession': analysis.bestJobTitle,
      'city': preferences?.preferredCity ?? '',
      'skills': analysis.skills,
      'experienceYears': math.max(
        analysis.experienceYears,
        preferences?.experienceYears ?? 0,
      ),
    });

    final jobs = answer['jobs'];
    if (jobs is! List) {
      throw const BackendException(BackendException.badAnswer);
    }
    return jobs
        .whereType<Map>()
        .map((job) => JobMatchModel.fromJson(Map<String, dynamic>.from(job)))
        .where((job) => job.title.isNotEmpty)
        .toList();
  }
}
