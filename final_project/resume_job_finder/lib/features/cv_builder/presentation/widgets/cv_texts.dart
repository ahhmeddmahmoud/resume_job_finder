import '../../../../core/localization/app_strings.dart';
import '../../models/cv_document.dart';

String cvPartLabel(AppStrings strings, CvPart part) => switch (part) {
      CvPart.basics => strings.tr('البيانات الأساسية', 'Your details'),
      CvPart.experience => strings.tr('الخبرة', 'Experience'),
      CvPart.education => strings.tr('الدراسة', 'Education'),
      CvPart.skills => strings.tr('المهارات', 'Skills'),
      CvPart.projects => strings.tr('المشاريع', 'Projects'),
      CvPart.languages =>
        strings.tr('اللغات والشهادات', 'Languages and certificates'),
      CvPart.summary => strings.tr('نبذة عنك', 'Summary'),
    };

String cvTemplateLabel(AppStrings strings, CvTemplate template) =>
    switch (template) {
      CvTemplate.classic => strings.tr('كلاسيك', 'Classic'),
      CvTemplate.modern => strings.tr('حديث', 'Modern'),
      CvTemplate.firstStep => strings.tr('أول خطوة', 'First step'),
    };

String cvIssueText(AppStrings strings, CvIssue issue, CvPart part) {
  final label = cvPartLabel(strings, part);
  return switch (issue) {
    CvIssue.nameMissing => strings.tr('اكتب اسمك', 'Add your name'),
    CvIssue.contactMissing =>
      strings.tr('اكتب إيميلك أو رقمك', 'Add your email or phone'),
    CvIssue.empty => strings.tr(
        'ضيف خبرة أو دراسة أو مشروع',
        'Add a job, a degree or a project',
      ),
    CvIssue.titleMissing => strings.tr(
        'فيه حاجة من غير اسم في «$label»',
        'Something in "$label" has no title',
      ),
    CvIssue.arabicText => strings.tr(
        'فيه كلام عربي في «$label»، حوّله إنجليزي',
        'Turn the Arabic text in "$label" into English',
      ),
    CvIssue.unfilledBrackets => strings.tr(
        'كمّل اللي بين [ ] في «$label»',
        'Fill in the [ ] in "$label"',
      ),
  };
}

/// What to tell the person when the server refused, or was not reached.
String cvErrorText(AppStrings strings, String code) => switch (code) {
      'offline' => strings.tr(
          'مفيش اتصال بالإنترنت. اتأكد منه وجرّب تاني.',
          'No internet connection. Check it and try again.',
        ),
      'daily_limit' => strings.tr(
          'خلّصت مساعدات الـ AI النهارده. كمّل بنفسك أو جرّب بكرة.',
          'You used all the AI help for today. Go on by yourself, or try '
              'tomorrow.',
        ),
      'not_a_cv' || 'cv_text_missing' => strings.tr(
          'الملف ده مش باين إنه سيرة ذاتية. اختار ملف تاني أو ابدأ من الأول.',
          'This file does not look like a CV. Pick another, or start fresh.',
        ),
      'notes_missing' => strings.tr(
          'املا الخبرة أو الدراسة الأول عشان نكتب منها.',
          'Fill in your experience or education first.',
        ),
      _ => strings.tr(
          'الـ AI مش متاح دلوقتي. جرّب بعد شوية أو كمّل بنفسك.',
          'The AI is not available now. Try later, or go on by yourself.',
        ),
    };
