import 'package:flutter_test/flutter_test.dart';
import 'package:resume_job_finder/features/career_preferences/models/career_preferences_model.dart';
import 'package:resume_job_finder/features/jobs/data/jsearch_jobs_repository.dart';
import 'package:resume_job_finder/features/resume_matching/services/gemini_resume_service.dart';
import 'package:resume_job_finder/features/resume_matching/services/local_resume_analyzer.dart';

void main() {
  const analyzer = LocalResumeAnalyzer();

  test('CV skills take priority over a conflicting preferred track', () {
    final result = analyzer.analyze(
      fileName: 'frontend.pdf',
      resumeText: 'React TypeScript JavaScript HTML CSS frontend projects',
      preferences: const CareerPreferencesModel(
        track: 'Flutter',
        experienceLevel: 'Junior',
        experienceYears: 1,
        workType: 'Full-time',
        preferredCity: 'Cairo',
      ),
    );

    expect(result.bestJobTitle, 'Frontend Developer');
    expect(result.skills, containsAll(['React', 'TypeScript', 'JavaScript']));
    expect(result.skills, isNot(contains('Java')));
    expect(result.recommendedJobs, isNotEmpty);
    expect(
      result.recommendedJobs.every((job) => !job.title.contains('Flutter')),
      isTrue,
    );
  });

  test('Data skills produce a data analyst track and matching sample jobs', () {
    final result = analyzer.analyze(
      fileName: 'data.pdf',
      resumeText: 'Python SQL Excel Power BI pandas data analyst',
    );

    expect(result.bestJobTitle, 'Data Analyst');
    expect(result.recommendedJobs.first.title, contains('Data Analyst'));
    expect(result.skills, containsAll(['Python', 'SQL / SQLite', 'Power BI']));
  });

  test('unrelated skills do not count as core track matches', () {
    final result = analyzer.analyze(
      fileName: 'unrelated.pdf',
      resumeText: 'C# and .NET developer',
      preferences: const CareerPreferencesModel(
        track: 'Flutter',
        experienceLevel: 'مبتدئ',
        experienceYears: 0,
        workType: 'عن بعد',
        preferredCity: 'القاهرة',
      ),
    );

    expect(result.bestJobTitle, 'Flutter Developer');
    expect(result.skills, ['C# / .NET']);
    expect(result.matchedSkills, isEmpty);
  });

  test('sample job titles translate Arabic experience levels to English', () {
    final result = analyzer.analyze(
      fileName: 'flutter.pdf',
      resumeText: 'Flutter Dart BLoC Firebase',
      preferences: const CareerPreferencesModel(
        track: 'Flutter',
        experienceLevel: 'متوسط',
        experienceYears: 3,
        workType: 'عن بعد',
        preferredCity: 'القاهرة',
      ),
    );

    expect(result.recommendedJobs.first.title, startsWith('Mid-level'));
  });

  test('missing Gemini key uses the local analyzer immediately', () async {
    final service = GeminiResumeService(apiKey: '', localAnalyzer: analyzer);
    final result = await service.analyzeResume(
      fileName: 'backend.pdf',
      resumeText: 'Python Django FastAPI PostgreSQL backend developer',
    );

    expect(result.isLocalFallback, isTrue);
    expect(result.bestJobTitle, 'Backend Developer');
  });

  group('job skill matching', () {
    final repository = JSearchJobsRepository();

    tearDownAll(repository.close);

    test('reports job requirements missing from the CV', () {
      final result = repository.computeMatchBreakdown(
        title: 'Python Developer',
        description: 'Build services using Python and Node.js.',
        skills: ['Python'],
        targetRole: 'Python Developer',
      );

      expect(result.matchedSkills, ['Python']);
      expect(result.missingSkills, ['Node.js']);
      expect(result.score, 70);
    });

    test('recognises skills that the AI wrote as one combined skill', () {
      final result = repository.computeMatchBreakdown(
        title: 'Flutter Developer',
        description: 'Flutter and Dart.',
        skills: ['Flutter & Dart'],
        targetRole: 'Flutter Developer',
      );

      expect(result.matchedSkills, ['Flutter', 'Dart']);
      expect(result.missingSkills, isEmpty);
    });

    test('does not match Java inside JavaScript or Git inside digital', () {
      final java = repository.computeMatchBreakdown(
        title: 'JavaScript Developer',
        description: '',
        skills: ['Java'],
        targetRole: '',
      );
      final git = repository.computeMatchBreakdown(
        title: 'Digital Publisher',
        description: '',
        skills: ['Git & GitHub'],
        targetRole: '',
      );

      expect(java.matchedSkills, isEmpty);
      expect(java.missingSkills, ['JavaScript']);
      expect(git.matchedSkills, isEmpty);
      expect(git.missingSkills, isEmpty);
      expect(git.score, 0);
    });

    test('matches punctuation skills C++, C# and .NET as whole terms', () {
      final result = repository.computeMatchBreakdown(
        title: 'C++ and .NET Engineer',
        description: 'C# experience required.',
        skills: ['C++', 'C# / .NET'],
        targetRole: '',
      );

      expect(result.matchedSkills, containsAll(['C++', 'C# / .NET']));
      expect(result.missingSkills, isEmpty);
    });
  });
}
