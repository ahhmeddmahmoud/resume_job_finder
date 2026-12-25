import 'package:flutter_test/flutter_test.dart';
import 'package:resume_job_finder/features/cv_builder/models/cv_document.dart';
import 'package:resume_job_finder/features/cv_builder/models/cv_layout.dart';
import 'package:resume_job_finder/features/cv_builder/services/cv_pdf.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

const _cv = CvDocument(
  name: 'Mona Adel',
  jobTitle: 'Accountant',
  email: 'mona@example.com',
  phone: '0100 000 0000',
  summary: 'Accountant with two years of experience.',
  experience: [
    CvEntry(
      title: 'Senior Accountant',
      place: 'Al Nour Trading, Cairo',
      dates: 'Mar 2024 \u2013 Present',
      points: ['Closed the accounts of three branches'],
    ),
  ],
  education: [CvEntry(title: 'B.Com.', place: 'Cairo University')],
  skills: ['Excel', 'VAT'],
  languages: ['Arabic (native)'],
);

/// Reads a PDF the way an applicant tracking system does.
({String text, int pages}) _read(List<int> bytes) {
  final document = PdfDocument(inputBytes: bytes);
  final result = (
    text: PdfTextExtractor(document).extractText(),
    pages: document.pages.count,
  );
  document.dispose();
  return result;
}

void main() {
  test('a CV survives being saved and loaded', () {
    expect(CvDocument.fromJson(_cv.toJson()), _cv);
    expect(CvDocument.fromJson(const {}), const CvDocument());
  });

  test('every template gives one page with readable text in order', () {
    for (final template in CvTemplate.values) {
      final pdf = _read(buildCvPdf(_cv.copyWith(template: template)));
      expect(pdf.pages, 1);
      for (final expected in [
        'Mona Adel',
        'mona@example.com',
        'Senior Accountant',
        'Mar 2024 - Present',
        'Closed the accounts of three branches',
        'Excel, VAT',
      ]) {
        expect(pdf.text, contains(expected), reason: template.name);
      }
      expect(
        pdf.text.indexOf('Education') < pdf.text.indexOf('Senior Accountant'),
        template == CvTemplate.firstStep,
      );
    }
  });

  test('a project link can be read and opened', () {
    final bytes = buildCvPdf(
      _cv.withEntries(
        CvPart.projects,
        const [CvEntry(title: 'JobMatch', link: 'github.com/mona/jobmatch')],
      ),
    );
    final text = _read(bytes).text;
    expect(text, contains('JobMatch'));
    expect(text, contains('GitHub'));

    final document = PdfDocument(inputBytes: bytes);
    // The package reads a saved web link back as this type.
    final link = document.pages[0].annotations[0] as PdfTextWebLink;
    expect(link.url, 'https://github.com/mona/jobmatch');
    document.dispose();

    expect(cvLinkLabel('https://www.mona.dev/work'), 'mona.dev');
    expect(cvLinkLabel('not a link'), 'Link');
  });

  test('a long CV continues on the next page and loses nothing', () {
    final points = [for (var i = 1; i <= 90; i++) 'Finished task number $i'];
    final pdf = _read(
      buildCvPdf(
        _cv.withEntries(
          CvPart.experience,
          [CvEntry(title: 'Engineer', points: points)],
        ),
      ),
    );
    expect(pdf.pages, greaterThan(1));
    expect(pdf.text, contains('Finished task number 1'));
    expect(pdf.text, contains('Finished task number 90'));
    expect(pdf.text, contains('Languages'));
  });

  test('a skill is found when it is written in another way', () {
    final cv = _cv.copyWith(skills: ['BLoC / Cubit', 'Git']);
    expect(cv.mentionsSkill('State Management (Bloc/Provider)'), isTrue);
    expect(cv.mentionsSkill('Unit Testing'), isFalse);
  });

  test('the CV says what must be fixed before the download', () {
    expect(_cv.issues, isEmpty);
    expect(
      const CvDocument().issues.map((issue) => issue.$1),
      [CvIssue.nameMissing, CvIssue.contactMissing, CvIssue.empty],
    );
    final untitled =
        _cv.withEntries(CvPart.projects, const [CvEntry(place: 'Cairo')]);
    expect(untitled.isFilled(CvPart.projects), isFalse);
    expect(untitled.issues, [(CvIssue.titleMissing, CvPart.projects)]);
    expect(
      _cv.copyWith(skills: ['محاسبة']).issues,
      [(CvIssue.arabicText, CvPart.skills)],
    );
    expect(
      _cv.copyWith(summary: 'Led [number] people.').issues,
      [(CvIssue.unfilledBrackets, CvPart.summary)],
    );
  });
}
