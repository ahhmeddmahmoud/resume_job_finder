import 'package:material_ui/material_ui.dart';

/// Simple bilingual (Arabic / English) string helper.
/// Uses the active [Locale] from [Localizations.localeOf(context)].
class AppStrings {
  AppStrings._(this.isArabic);

  final bool isArabic;

  static AppStrings of(BuildContext context) {
    final code = Localizations.localeOf(context).languageCode;
    return AppStrings._(code == 'ar');
  }

  static AppStrings forLocaleCode(String code) => AppStrings._(code == 'ar');

  String tr(String ar, String en) => isArabic ? ar : en;

  // Common
  String get next => tr('التالي', 'Next');
  String get skip => tr('تخطي', 'Skip');
  String get getStarted => tr('ابدأ الآن', 'Get Started');
  String get saveAndContinue => tr('حفظ والمتابعة', 'Save & Continue');
  String get loading => tr('جاري التحميل...', 'Loading...');
  String get backToLogin => tr('العودة لتسجيل الدخول', 'Back to Login');
  String get switchLanguage => tr('English', 'العربية');
  String get tabHome => tr('الرئيسية', 'Home');
  String get tabJobs => tr('الوظائف', 'Jobs');
  String get tabSaved => tr('المحفوظة', 'Saved');
  String get tabApplications => tr('طلباتي', 'Applications');
  String get tabProfile => tr('حسابي', 'Profile');

  // Onboarding
  String get onboardingTitle1 => tr(
        'شغل أحلامك أقرب بخطوة',
        'Your Dream Job Is One Step Closer',
      );
  String get onboardingDesc1 => tr(
        'ارفع سيرتك الذاتية بسهولة ودع النظام يحلل خبراتك ومشروعاتك بدقة.',
        'Upload your resume easily and let the system analyze your experience and projects accurately.',
      );
  String get onboardingTitle2 => tr(
        'اعرف نقاط قوتك ومهاراتك',
        'Know Your Strengths and Skills',
      );
  String get onboardingDesc2 => tr(
        'اكتشف المهارات المطلوبة في سوق العمل وسد الفجوات المهنية بثقة.',
        'Discover in-demand market skills and bridge your career gaps with confidence.',
      );
  String get onboardingTitle3 => tr(
        'وظيفتك المناسبة أقرب مما تتخيل',
        'Your Right Job Is Closer Than You Think',
      );
  String get onboardingDesc3 => tr(
        'احصل على ترشيحات وظائف مخصصة تناسب تخصصك ومستوى خبرتك ومدينتك.',
        'Get personalized job recommendations matching your track, experience, and preferred city.',
      );

  // Auth - Login
  String get loginTitle =>
      tr('وحشتنا!\nكمّل خطوتك', 'Welcome back!\nTake the next step');
  String get loginSubtitle => tr(
        'سجّل دخولك للمتابعة إلى فرصك الوظيفية',
        'Sign in to continue to your career opportunities',
      );
  String get emailLabel => tr('البريد الإلكتروني', 'Email Address');
  String get emailHint => tr('example@domain.com', 'example@domain.com');
  String get passwordLabel => tr('كلمة المرور', 'Password');
  String get currentPasswordLabel =>
      tr('كلمة المرور الحالية', 'Current Password');
  String get passwordHint => tr('اكتب كلمة المرور', 'Enter your password');
  String get forgotPassword => tr('نسيت كلمة المرور؟', 'Forgot Password?');
  String get loginButton => tr('تسجيل الدخول', 'Sign In');
  String get orContinueWith => tr('أو', 'or');
  String get continueWithGoogle =>
      tr('الدخول بحساب Google', 'Sign in with Google');
  String get noAccount => tr('ليس لديك حساب؟', "Don't have an account?");
  String get createAccount => tr('إنشاء حساب', 'Create Account');

  // Auth - Sign Up
  String get signUpTitle => tr('إنشاء حساب جديد', 'Create Account');
  String get signUpSubtitle => tr(
        'أنشئ حسابك لتخصيص تفضيلاتك المهنية والوظيفية',
        'Create your account to personalize your career preferences',
      );
  String get fullNameLabel => tr('الاسم الكامل', 'Full Name');
  String get fullNameHint => tr('أحمد محمد علي', 'Ahmed Mohamed Ali');
  String get confirmPasswordLabel =>
      tr('تأكيد كلمة المرور', 'Confirm Password');
  String get acceptTerms => tr(
        'أوافق على الشروط والأحكام وسياسة الخصوصية',
        'I agree to the Terms & Conditions and Privacy Policy',
      );
  String get termsRequiredError => tr(
        'يجب الموافقة على الشروط والأحكام للمتابعة.',
        'You must accept the Terms & Conditions to continue.',
      );
  String get alreadyHaveAccount =>
      tr('لديك حساب بالفعل؟', 'Already have an account?');

  // Auth - Forgot & Reset Password
  String get forgotPasswordTitle =>
      tr('استرجاع كلمة المرور', 'Forgot Password');
  String get forgotPasswordSubtitle => tr(
        'أدخل بريدك الإلكتروني المسجل وسنرسل لك رابط إعادة التعيين.',
        'Enter your registered email and we will send you a reset link.',
      );
  String get sendResetLink => tr('إرسال رابط الاسترجاع', 'Send Reset Link');
  String get resetLinkSentSuccess => tr(
        'تم إرسال رابط إعادة تعيين كلمة المرور إلى بريدك الإلكتروني.',
        'A password reset link has been sent to your email address.',
      );

  String get resetPasswordTitle =>
      tr('تعيين كلمة مرور جديدة', 'Reset Password');
  String get resetPasswordSubtitle => tr(
        'اختر كلمة مرور قوية لحماية حسابك.',
        'Choose a strong password to protect your account.',
      );
  String get newPasswordLabel => tr('كلمة المرور الجديدة', 'New Password');
  String get resetPasswordButton => tr('حفظ كلمة المرور', 'Save Password');
  String get resetPasswordSuccess => tr(
        'تم تحديث كلمة المرور بنجاح.',
        'Password updated successfully.',
      );

  // Career Preferences
  String get preferencesTitle => tr('التفضيلات المهنية', 'Career Preferences');
  String get preferencesSubtitle => tr(
        'اختر مجالك وخبرتك لنرشح لك الوظائف الأنسب.',
        'Select your field and experience for better job matches.',
      );
  String get trackLabel => tr('مجالك', 'Your Field');
  String get jobTitleLabel =>
      tr('بتدوّر على وظيفة إيه؟', 'Which Job Do You Want?');
  String get experienceLevelLabel => tr('مستوى الخبرة', 'Experience Level');
  String get experienceYearsLabel => tr('سنوات الخبرة', 'Years of Experience');
  String get workTypeLabel => tr('نوع العمل', 'Work Type');
  String get preferredCityLabel => tr('المدينة المفضلة', 'Preferred City');
  String experienceYears(int years) {
    final arabic = switch (years) {
      0 => 'أقل من سنة',
      1 => 'سنة واحدة',
      2 => 'سنتين',
      <= 10 => '$years سنوات',
      _ => '$years سنة',
    };
    final english = switch (years) {
      0 => 'Less than a year',
      1 => '1 year',
      _ => '$years years',
    };
    return tr(arabic, english);
  }

  String get preferencesValidationError => tr(
        'يرجى استكمال جميع التفضيلات المطلوبة قبل المتابعة.',
        'Please complete all required preferences before continuing.',
      );

  /// Explains a [BackendException] code to the user.
  String serverError(String code) => switch (code) {
        'offline' => tr(
            'ما قدرناش نوصل للسيرفر. اتأكد من الإنترنت وجرّب تاني.',
            'Could not reach the server. Check your connection and try again.',
          ),
        'sign_in_required' => tr(
            'سجّل دخولك من جديد وجرّب تاني.',
            'Please sign in again and retry.',
          ),
        'daily_limit' => tr(
            'وصلت للحد اليومي. جرّب تاني بكرة.',
            'You reached the daily limit. Please try again tomorrow.',
          ),
        'cv_text_missing' => tr(
            'السيرة ما فيهاش نص كفاية. ارفع PDF مكتوب، مش صورة.',
            'The CV has too little text. Upload a text PDF, not a scan.',
          ),
        'not_a_cv' => tr(
            'الملف ده مش باين إنه سيرة ذاتية. اختار ملف تاني.',
            'This file does not look like a CV. Please choose another one.',
          ),
        'ai_unavailable' => tr(
            'الذكاء الاصطناعي عليه ضغط دلوقتي. جرّب تاني بعد شوية.',
            'The AI service is busy now. Please try again shortly.',
          ),
        'jobs_quota' => tr(
            'رصيد البحث عن الوظائف خلص مؤقتًا. جرّب في وقت تاني.',
            'The job search quota is used up for now. Please try later.',
          ),
        'jobs_unavailable' => tr(
            'البحث عن الوظائف مش متاح دلوقتي. جرّب تاني بعد شوية.',
            'Job search is unavailable now. Please try again shortly.',
          ),
        _ => tr(
            'حصلت مشكلة في السيرفر. جرّب تاني بعد شوية.',
            'Something went wrong on the server. Please try again shortly.',
          ),
      };
}
