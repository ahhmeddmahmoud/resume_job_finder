import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:resume_job_finder/core/network/backend_client.dart';
import 'package:resume_job_finder/features/career_preferences/models/career_preferences_model.dart';
import 'package:resume_job_finder/features/jobs/data/job_search_repository.dart';
import 'package:resume_job_finder/features/resume_matching/models/resume_analysis_model.dart';
import 'package:resume_job_finder/features/resume_matching/services/resume_analysis_service.dart';

http.Response _json(Object body, [int status = 200]) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), status);

BackendClient _backend(
  http.Response Function(http.Request request) answer, {
  String? token = 'token-1',
}) =>
    BackendClient(
      idToken: () async => token,
      baseUrl: 'https://server.test',
      client: MockClient((request) async => answer(request)),
    );

Matcher _failsWith(String code) => throwsA(
      isA<BackendException>().having((e) => e.code, 'code', code),
    );

const _nurse = ResumeAnalysisModel(
  fileName: 'cv.pdf',
  bestJobTitle: 'Nurse',
  experienceYears: 1,
  matchPercentage: 70,
  summary: '',
  skills: ['Patient care'],
  matchedSkills: ['Patient care'],
  strengths: [],
  missingSkills: [],
  recommendedJobs: [],
);

CareerPreferencesModel _preferences({String jobTitle = ''}) =>
    CareerPreferencesModel(
      track: 'Healthcare',
      jobTitle: jobTitle,
      experienceLevel: 'متوسط',
      experienceYears: 3,
      workType: 'في المكتب',
      preferredCity: 'القاهرة',
    );

void main() {
  group('BackendClient', () {
    test('sends the Firebase token and reads Arabic answers', () async {
      late http.Request sent;
      final backend = _backend((request) {
        sent = request;
        return _json({'title': 'محاسب'});
      });

      expect(await backend.post('/v1/jobs', {'a': 1}), {'title': 'محاسب'});
      expect(sent.url.toString(), 'https://server.test/v1/jobs');
      expect(sent.headers['authorization'], 'Bearer token-1');
    });

    test('reports the code that the server gives', () {
      final backend = _backend((_) => _json({'error': 'daily_limit'}, 429));
      expect(backend.post('/v1/jobs', {}), _failsWith('daily_limit'));
    });

    test('reports a lost connection and an unreadable answer', () {
      final lost = _backend((_) => throw http.ClientException('no network'));
      final broken = _backend((_) => http.Response('<html>', 502));
      expect(lost.post('/v1/jobs', {}), _failsWith('offline'));
      expect(broken.post('/v1/jobs', {}), _failsWith('server_error'));
    });

    test('never calls the server for a signed-out user', () {
      final backend = _backend((_) => fail('called'), token: null);
      expect(backend.post('/v1/jobs', {}), _failsWith('sign_in_required'));
    });
  });

  group('ResumeAnalysisService', () {
    test('analyses a CV from outside programming', () async {
      late Map<String, dynamic> sent;
      final service = ResumeAnalysisService(_backend((request) {
        sent = jsonDecode(request.body) as Map<String, dynamic>;
        return _json({
          'bestJobTitle': 'Nurse',
          'experienceYears': 3,
          'matchPercentage': 75,
          'skillsScore': 80,
          'experienceScore': 70,
          'clarityScore': null,
          'skills': ['Patient care'],
        });
      }));

      final result = await service.analyzeResume(
        fileName: 'nurse.pdf',
        resumeText: 'x' * 40000,
        languageCode: 'ar',
        preferences: _preferences(jobTitle: 'ممرضة'),
      );

      expect(result.bestJobTitle, 'Nurse');
      expect(result.fileName, 'nurse.pdf');
      expect(result.matchPercentage, 75);
      expect(result.clarityScore, isNull);
      expect(sent['field'], 'Healthcare - ممرضة');
      expect(sent['resumeText'], hasLength(30000));
    });

    test('does not show a result that has no score', () {
      final service = ResumeAnalysisService(
        _backend(
          (_) => _json({'bestJobTitle': 'Nurse', 'matchPercentage': null}),
        ),
      );
      expect(
        service.analyzeResume(
          fileName: 'cv.pdf',
          resumeText: 'text',
          languageCode: 'ar',
        ),
        _failsWith('ai_unavailable'),
      );
    });
  });

  group('JobSearchRepository', () {
    test('searches the wanted job, but sends the CV profession too', () async {
      final sent = <Map<String, dynamic>>[];
      final repository = JobSearchRepository(_backend((request) {
        sent.add(jsonDecode(request.body) as Map<String, dynamic>);
        return _json({
          'jobs': [
            {'title': 'Nurse', 'matchPercentage': 90, 'isRealJob': true},
            {'title': 'Head nurse', 'matchPercentage': null},
          ],
        });
      }));

      final jobs = await repository.fetchJobs(
        analysis: _nurse,
        preferences: _preferences(jobTitle: 'مشرفة تمريض'),
      );
      await repository.fetchJobs(
        analysis: _nurse,
        preferences: _preferences(),
      );

      expect(jobs.map((job) => job.matchPercentage), [90, null]);
      expect(jobs.first.isRealJob, isTrue);
      expect(sent[0]['title'], 'مشرفة تمريض');
      expect(sent[0]['profession'], 'Nurse');
      expect(sent[0]['experienceYears'], 3);
      expect(sent[1]['title'], 'Nurse');
    });

    test('an empty search is not an error', () async {
      final repository = JobSearchRepository(
        _backend((_) => _json({'jobs': <Object>[]})),
      );
      expect(
        await repository.fetchJobs(analysis: _nurse, preferences: null),
        isEmpty,
      );
    });
  });

  test('programming tracks saved by older versions become a field', () {
    final old = CareerPreferencesModel.fromJson(const {'track': 'Flutter'});
    final current =
        CareerPreferencesModel.fromJson(_preferences(jobTitle: 'x').toJson());

    expect(old.track, 'Software & IT');
    expect(old.jobTitle, isEmpty);
    expect(current, _preferences(jobTitle: 'x'));
  });
}
