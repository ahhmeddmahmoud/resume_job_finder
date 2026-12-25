import 'package:material_ui/material_ui.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../cubit/interview_cubit.dart';

/// Says what went wrong and what to do about it.
class InterviewErrorNote extends StatelessWidget {
  const InterviewErrorNote({super.key, required this.code});

  final String code;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final message = switch (code) {
      InterviewCubit.microphoneDenied => strings.tr(
          'محتاجين إذن المايك عشان نسمعك. افتحه من إعدادات الموبايل.',
          'We need the microphone to hear you. Allow it in phone settings.',
        ),
      'daily_limit' => strings.tr(
          'خلّصت مقابلات النهارده. جرّب بكرة.',
          'You used all your interviews for today. Try again tomorrow.',
        ),
      'offline' => strings.tr(
          'مفيش اتصال بالإنترنت. اتأكد منه وجرّب تاني.',
          'No internet connection. Check it and try again.',
        ),
      InterviewCubit.callLost => strings.tr(
          'المكالمة اتقطعت. اتأكد من النت وجرّب تاني.',
          'The call dropped. Check your internet and try again.',
        ),
      InterviewCubit.reviewFailed => strings.tr(
          'ما قدرناش نقيّم إجاباتك دلوقتي. جرّب تاني بعد شوية.',
          'We could not review your answers now. Try again later.',
        ),
      'no_answers' => strings.tr(
          'إجاباتك كانت قصيرة أوي على التقييم.',
          'Your answers were too short to review.',
        ),
      _ => strings.tr(
          'المقابلة مش متاحة دلوقتي. جرّب بعد شوية.',
          'The interview is not available now. Try again later.',
        ),
    };
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.softAmber(context),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Text(message, style: const TextStyle(height: 1.6)),
    );
  }
}
