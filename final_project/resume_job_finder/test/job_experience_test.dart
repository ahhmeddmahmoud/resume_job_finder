import 'package:flutter_test/flutter_test.dart';
import 'package:resume_job_finder/features/jobs/services/job_experience.dart';

int? _years(String title, [String description = '']) =>
    JobExperience.requiredYears(title: title, description: description);

void main() {
  test('reads the level from the title', () {
    expect(_years('Senior Flutter Engineer'), 5);
    expect(_years('Lead Mobile Developer'), 7);
    expect(_years('Junior Flutter Developer'), 0);
    expect(_years('Flutter Developer'), isNull);
    expect(_years('Internal Tools Developer'), isNull);
  });

  test('years written in the post win over the title', () {
    expect(_years('Senior Developer', '3+ years of experience'), 3);
    expect(_years('Flutter Developer', '3-5 years of experience'), 3);
    expect(_years('Flutter Developer', 'Experience: 2 to 4 years'), 2);
  });

  test('reads Arabic posts and Arabic digits', () {
    expect(_years('مطور Flutter', 'خبرة لا تقل عن ٣ سنوات'), 3);
    expect(_years('مطور Flutter', 'من 2 إلى 4 سنوات خبرة'), 2);
  });

  test('ignores the age of the company', () {
    expect(_years('Developer', 'We have 10 years of experience'), isNull);
    expect(_years('Developer', '25 years of experience in tech'), isNull);
  });

  test('takes 10 points per missing year, up to 50', () {
    expect(JobExperience.missingYears(required: 5, candidate: 1), 4);
    expect(JobExperience.missingYears(required: 2, candidate: 5), 0);
    expect(JobExperience.missingYears(required: null, candidate: 0), 0);
    expect(JobExperience.adjustScore(100, missingYears: 0), 100);
    expect(JobExperience.adjustScore(100, missingYears: 4), 60);
    expect(JobExperience.adjustScore(100, missingYears: 7), 50);
    expect(JobExperience.adjustScore(30, missingYears: 7), 0);
  });
}
