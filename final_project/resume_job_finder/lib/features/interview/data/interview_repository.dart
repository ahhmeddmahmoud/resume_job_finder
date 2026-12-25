import '../../../core/network/backend_client.dart';
import '../../../core/storage/local_storage_service.dart';
import '../../resume_matching/models/resume_analysis_model.dart';
import '../cubit/interview_state.dart';
import '../models/interview_report.dart';

/// Where the app connects to for one voice interview.
class InterviewPass {
  const InterviewPass({required this.url, required this.model});

  /// Holds a pass that works once and for a few minutes, so never log it.
  final String url;
  final String model;
}

/// What an interview is about.
class InterviewSubject {
  const InterviewSubject({
    required this.job,
    required this.analysis,
    required this.isArabic,
  });

  final JobMatchModel job;
  final ResumeAnalysisModel? analysis;
  final bool isArabic;

  Map<String, dynamic> toJson() => {
        'jobTitle': job.title,
        'company': job.companyType,
        'jobDescription': job.description ?? '',
        'missingSkills': job.missingSkills,
        'requiredExperienceYears': job.requiredExperienceYears,
        'cvSummary': analysis?.summary ?? '',
        'skills': analysis?.skills ?? const <String>[],
        'language': isArabic ? 'ar' : 'en',
      };
}

/// Asks the JobMatch server to prepare an interview, and to review it later.
class InterviewRepository {
  const InterviewRepository(this._backend, this._storage);

  final BackendClient _backend;
  final LocalStorageService _storage;

  /// Throws a [BackendException] when the interview cannot start.
  Future<InterviewPass> prepare(InterviewSubject subject) async {
    final answer = await _backend.post('/v1/interview', {
      ...subject.toJson(),
      'askedBefore': _storage.interviewQuestions,
    });

    final url = answer['url'];
    final model = answer['model'];
    if (url is! String || model is! String) {
      throw const BackendException(BackendException.badAnswer);
    }
    if (answer['questions'] case final List<dynamic> questions) {
      await _storage.addInterviewQuestions(
        questions.whereType<String>().toList(),
      );
    }
    return InterviewPass(url: url, model: model);
  }

  /// Throws a [BackendException] when the answers cannot be reviewed.
  Future<InterviewReport> review(
    InterviewSubject subject,
    List<InterviewLine> lines,
  ) async {
    final answer = await _backend.post('/v1/interview/report', {
      ...subject.toJson(),
      'lines': [
        for (final line in lines) {'isUser': line.isUser, 'text': line.text},
      ],
    });
    final report = InterviewReport.fromJson(answer);
    if (report == null) {
      throw const BackendException(BackendException.badAnswer);
    }
    return report;
  }
}
