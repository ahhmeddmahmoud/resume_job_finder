import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:resume_job_finder/features/career_preferences/models/career_preferences_model.dart';
import 'package:resume_job_finder/features/jobs/data/jsearch_jobs_repository.dart';
import 'package:resume_job_finder/features/resume_matching/models/resume_analysis_model.dart';

ResumeAnalysisModel _analysis() => const ResumeAnalysisModel(
      fileName: 'cv.pdf',
      bestJobTitle: 'Flutter Developer',
      experienceYears: 2,
      matchPercentage: 70,
      summary: '',
      skills: ['Flutter'],
      matchedSkills: ['Flutter'],
      strengths: [],
      missingSkills: [],
      recommendedJobs: [],
    );

const _preferences = CareerPreferencesModel(
  track: 'Flutter',
  experienceLevel: 'مبتدئ',
  experienceYears: 2,
  workType: 'عن بعد',
  preferredCity: 'Cairo',
);

const _fallback = JobMatchModel(
  title: 'Local fallback',
  companyType: '',
  location: '',
  workType: '',
  matchPercentage: 0,
  matchReason: '',
);

http.Response _liveResponse() => http.Response(
      jsonEncode({
        'data': [
          {
            'job_id': 'live-1',
            'job_title': 'Flutter Developer',
            'job_description': 'Flutter experience',
          }
        ],
      }),
      200,
    );

void main() {
  test('forceRefresh bypasses cached jobs and replaces them on success',
      () async {
    var requests = 0;
    final repository = JSearchJobsRepository(
      apiKey: 'test-key',
      client: MockClient((_) async {
        requests++;
        return _liveResponse();
      }),
    );
    addTearDown(repository.close);

    final arguments = {
      'analysis': _analysis(),
      'preferences': _preferences,
      'fallbackJobs': const <JobMatchModel>[_fallback],
    };
    await repository.fetchJobs(
      analysis: arguments['analysis'] as ResumeAnalysisModel,
      preferences: arguments['preferences'] as CareerPreferencesModel,
      fallbackJobs: arguments['fallbackJobs'] as List<JobMatchModel>,
    );
    await repository.fetchJobs(
      analysis: _analysis(),
      preferences: _preferences,
      fallbackJobs: const [_fallback],
    );
    expect(requests, 1);

    final refreshed = await repository.fetchJobs(
      analysis: _analysis(),
      preferences: _preferences,
      fallbackJobs: const [_fallback],
      forceRefresh: true,
    );

    expect(requests, 2);
    expect(refreshed.single.id, 'live-1');
  });

  test('failed and empty searches do not cache fallback jobs', () async {
    for (final firstResponse in [
      http.Response('', 503),
      http.Response(jsonEncode({'data': []}), 200),
    ]) {
      var requests = 0;
      final repository = JSearchJobsRepository(
        apiKey: 'test-key',
        client: MockClient((_) async {
          requests++;
          return requests == 1 ? firstResponse : _liveResponse();
        }),
      );

      try {
        final fallback = await repository.fetchJobs(
          analysis: _analysis(),
          preferences: _preferences,
          fallbackJobs: const [_fallback],
        );
        expect(fallback.single.title, 'Local fallback');

        final retried = await repository.fetchJobs(
          analysis: _analysis(),
          preferences: _preferences,
          fallbackJobs: const [_fallback],
        );
        expect(retried.single.id, 'live-1');
        expect(requests, 2);
      } finally {
        repository.close();
      }
    }
  });

  test('maps Arabic city names to English queries and country codes', () async {
    final requests = <Uri>[];
    final repository = JSearchJobsRepository(
      apiKey: 'test-key',
      client: MockClient((request) async {
        requests.add(request.url);
        return http.Response(jsonEncode({'data': []}), 200);
      }),
    );
    addTearDown(repository.close);

    for (final city in ['القاهرة', 'الرياض', 'دبي']) {
      final preferences = CareerPreferencesModel(
        track: 'Flutter',
        experienceLevel: 'مبتدئ',
        experienceYears: 2,
        workType: 'عن بعد',
        preferredCity: city,
      );
      await repository.fetchJobs(
        analysis: _analysis(),
        preferences: preferences,
        fallbackJobs: const [_fallback],
      );
    }

    expect(requests.map((uri) => uri.queryParameters['country']),
        ['eg', 'sa', 'ae']);
    expect(requests[0].queryParameters['query'], contains('Cairo'));
    expect(requests[1].queryParameters['query'], contains('Riyadh'));
    expect(requests[2].queryParameters['query'], contains('Dubai'));
  });

  test('searches the whole country once when the city has no jobs', () async {
    final queries = <String?>[];
    final repository = JSearchJobsRepository(
      apiKey: 'test-key',
      searchCountryWhenEmpty: true,
      client: MockClient((request) async {
        queries.add(request.url.queryParameters['query']);
        return queries.length == 1
            ? http.Response(jsonEncode({'data': []}), 200)
            : _liveResponse();
      }),
    );
    addTearDown(repository.close);

    final jobs = await repository.fetchJobs(
      analysis: _analysis(),
      preferences: _preferences,
      fallbackJobs: const [_fallback],
    );

    expect(queries, [
      'Flutter Developer in Cairo',
      'Flutter Developer in Egypt',
    ]);
    expect(jobs.single.id, 'live-1');
  });

  test('a failed request is not repeated for the whole country', () async {
    var requests = 0;
    final repository = JSearchJobsRepository(
      apiKey: 'test-key',
      searchCountryWhenEmpty: true,
      client: MockClient((_) async {
        requests++;
        return http.Response('', 429);
      }),
    );
    addTearDown(repository.close);

    final jobs = await repository.fetchJobs(
      analysis: _analysis(),
      preferences: _preferences,
      fallbackJobs: const [_fallback],
    );

    expect(requests, 1);
    expect(jobs.single.title, 'Local fallback');
  });

  test('cleans stray quotes and the publisher from job data', () async {
    final repository = JSearchJobsRepository(
      apiKey: 'test-key',
      client: MockClient((_) async => http.Response.bytes(
            utf8.encode(jsonEncode({
              'data': [
                {
                  'job_id': 'live-2',
                  'job_title': '"Flutter Developer\u201D',
                  'job_location': 'Cairo \u2022 via Bayt.com',
                }
              ],
            })),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          )),
    );
    addTearDown(repository.close);

    final jobs = await repository.fetchJobs(
      analysis: _analysis(),
      preferences: _preferences,
      fallbackJobs: const [_fallback],
    );

    expect(jobs.single.title, 'Flutter Developer');
    expect(jobs.single.location, 'Cairo');
  });

  test('a senior job ranks below a junior job for a junior', () async {
    final repository = JSearchJobsRepository(
      apiKey: 'test-key',
      client: MockClient((_) async => http.Response(
            jsonEncode({
              'data': [
                {'job_id': 'senior', 'job_title': 'Senior Flutter Developer'},
                {'job_id': 'junior', 'job_title': 'Junior Flutter Developer'},
              ],
            }),
            200,
          )),
    );
    addTearDown(repository.close);

    final jobs = await repository.fetchJobs(
      analysis: _analysis(),
      preferences: _preferences,
      fallbackJobs: const [_fallback],
    );

    // Two years of experience against about five for a senior role.
    expect(jobs.map((job) => job.id), ['junior', 'senior']);
    expect(jobs.first.matchPercentage, 100);
    expect(jobs.first.missingExperienceYears, 0);
    expect(jobs.last.matchPercentage, 70);
    expect(jobs.last.requiredExperienceYears, 5);
    expect(jobs.last.missingExperienceYears, 3);
  });
}
