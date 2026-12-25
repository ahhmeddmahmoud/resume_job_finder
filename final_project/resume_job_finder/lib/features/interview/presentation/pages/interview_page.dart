import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/brand_widgets.dart';
import '../../../../core/widgets/gradient_primary_button.dart';
import '../../../jobs/presentation/widgets/job_cards.dart';
import '../../../resume_matching/cubit/resume_matching_cubit.dart';
import '../../../resume_matching/models/resume_analysis_model.dart';
import '../../cubit/interview_cubit.dart';
import '../../cubit/interview_state.dart';
import '../../data/interview_repository.dart';
import '../../services/screen_awake.dart';
import '../widgets/interview_error_note.dart';
import '../widgets/interview_result_view.dart';

/// Practice interview for a job, held as a voice call with the AI.
class InterviewPage extends StatefulWidget {
  const InterviewPage({super.key, required this.job});

  final JobMatchModel job;

  @override
  State<InterviewPage> createState() => _InterviewPageState();
}

class _InterviewPageState extends State<InterviewPage> {
  bool? _isArabic;
  bool _hasHeadphones = true;

  @override
  void dispose() {
    ScreenAwake.set(false);
    super.dispose();
  }

  void _start() {
    context.read<InterviewCubit>().start(
          InterviewSubject(
            job: widget.job,
            analysis: context.read<ResumeMatchingCubit>().state.analysis,
            isArabic: _isArabic ?? AppStrings.of(context).isArabic,
          ),
          hasHeadphones: _hasHeadphones,
        );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<InterviewCubit, InterviewState>(
      listenWhen: (before, now) => before.isInCall != now.isInCall,
      listener: (_, state) => ScreenAwake.set(state.isInCall),
      builder: (context, state) {
        if (state.isInCall || state.status == InterviewStatus.connecting) {
          return _CallView(job: widget.job, state: state);
        }
        final isOver = state.status == InterviewStatus.ended;
        return Scaffold(
          body: AnnotatedRegion<SystemUiOverlayStyle>(
            value: plainOverlayStyle(context),
            child: SafeArea(
              child: isOver
                  ? InterviewResultView(
                      state: state,
                      onReview: context.read<InterviewCubit>().review,
                      onPracticeAgain: _start,
                    )
                  : _buildIntro(state),
            ),
          ),
        );
      },
    );
  }

  Widget _buildIntro(InterviewState state) {
    final strings = AppStrings.of(context);
    final isArabic = _isArabic ?? strings.isArabic;
    final company = companyName(widget.job.companyType);

    return Column(
      children: [
        BrandTopBar(
          title: strings.tr('اتدرب على المقابلة', 'Practice interview'),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PersonPanel(
                  image: BrandImages.personFocused,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.job.title,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (company.isNotEmpty)
                        Text(
                          company,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.onBrandMuted,
                            fontSize: 13,
                          ),
                        ),
                    ],
                  ),
                ),
                if (state.error != null) ...[
                  const SizedBox(height: 16),
                  InterviewErrorNote(code: state.error!),
                ],
                const SizedBox(height: 22),
                Text(
                  strings.tr(
                    'مكالمة صوتية حوالي 10 دقايق. الـ AI هيسألك 5 أسئلة على '
                        'الوظيفة دي وعلى سيرتك، وفي الآخر تشوف درجتك وإزاي '
                        'تحسّن كل إجابة.',
                    'A voice call of about 10 minutes. The AI asks 5 questions '
                        'about this job and your CV, then you see your score and '
                        'how to improve each answer.',
                  ),
                  style: const TextStyle(fontSize: 15, height: 1.8),
                ),
                const SizedBox(height: 22),
                SectionTitle(strings.tr('لغة المقابلة', 'Interview language')),
                const SizedBox(height: 10),
                _TwoChoices(
                  first: 'عربي',
                  second: 'English',
                  isFirst: isArabic,
                  onChanged: (value) => setState(() => _isArabic = value),
                ),
                const SizedBox(height: 22),
                SectionTitle(strings.tr('هتسمع منين؟', 'How will you listen?')),
                const SizedBox(height: 10),
                _TwoChoices(
                  first: strings.tr('سماعة أذن', 'Earphones'),
                  second: strings.tr('سماعة الموبايل', 'Phone speaker'),
                  isFirst: _hasHeadphones,
                  onChanged: (value) => setState(() => _hasHeadphones = value),
                ),
                const SizedBox(height: 22),
                Text(
                  strings.tr(
                    'صوتك بيروح لـ Gemini من جوجل، وممكن جوجل تستخدمه في تحسين '
                        'منتجاتها. ماتقولش أرقام أو معلومات خاصة. إحنا مش '
                        'بنحفظ التسجيل.',
                    'Your voice goes to Google Gemini, and Google may use it to '
                        'improve its products. Do not share numbers or private '
                        'details. We do not keep the recording.',
                  ),
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.7,
                    color: AppColors.muted(context),
                  ),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: GradientPrimaryButton(
            label: state.error == null
                ? strings.tr('ابدأ المقابلة', 'Start the interview')
                : strings.tr('جرّب تاني', 'Try again'),
            isAccent: true,
            onPressed: _start,
          ),
        ),
      ],
    );
  }
}

/// The call itself: who is talking, what they say, mute and end.
class _CallView extends StatelessWidget {
  const _CallView({required this.job, required this.state});

  final JobMatchModel job;
  final InterviewState state;

  String get _clock {
    String two(int value) => value.toString().padLeft(2, '0');
    return '${two(state.elapsed.inMinutes)}:'
        '${two(state.elapsed.inSeconds.remainder(60))}';
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final cubit = context.read<InterviewCubit>();
    final isSpeaking = state.status == InterviewStatus.speaking;
    final statusText = switch (state.status) {
      InterviewStatus.connecting => strings.tr('بنوصّلك...', 'Connecting...'),
      InterviewStatus.speaking => strings.tr('بيتكلم', 'Talking'),
      _ => state.isMuted
          ? strings.tr('المايك مقفول', 'You are muted')
          : strings.tr('بيسمعك', 'Listening'),
    };

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) cubit.end();
      },
      child: Scaffold(
        backgroundColor: AppColors.primary,
        body: AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.light,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 16, 22, 28),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          job.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        _clock,
                        textDirection: TextDirection.ltr,
                        style: const TextStyle(
                          color: AppColors.onBrandMuted,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  _VoiceCircle(level: cubit.level, isInterviewer: isSpeaking),
                  const SizedBox(height: 24),
                  Text(
                    statusText,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    height: 130,
                    child: SingleChildScrollView(
                      // The newest words stay in view.
                      reverse: true,
                      child: Text(
                        state.lines.isEmpty ? '' : state.lines.last.text.trim(),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppColors.onBrandMuted,
                          fontSize: 16,
                          height: 1.8,
                        ),
                      ),
                    ),
                  ),
                  const Spacer(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _CallButton(
                        icon: state.isMuted
                            ? Icons.mic_off_rounded
                            : Icons.mic_rounded,
                        label: state.isMuted
                            ? strings.tr('افتح المايك', 'Unmute')
                            : strings.tr('كتم', 'Mute'),
                        color: AppColors.primaryDeep,
                        onPressed: state.isInCall ? cubit.toggleMute : null,
                      ),
                      const SizedBox(width: 36),
                      _CallButton(
                        icon: Icons.call_end_rounded,
                        label: strings.tr('إنهاء', 'End'),
                        color: AppColors.error,
                        onPressed: cubit.end,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Bars that move with the voice: coral for the AI, light for the person.
class _VoiceCircle extends StatelessWidget {
  const _VoiceCircle({required this.level, required this.isInterviewer});

  final ValueListenable<double>? level;
  final bool isInterviewer;

  static const List<double> _shape = [0.4, 0.7, 1, 0.65, 0.45];

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 200,
      height: 200,
      decoration: BoxDecoration(
        color: isInterviewer ? AppColors.accent : AppColors.lilac,
        shape: BoxShape.circle,
      ),
      child: level == null
          ? _buildBars(0)
          : ValueListenableBuilder<double>(
              valueListenable: level!,
              builder: (_, value, __) => _buildBars(value),
            ),
    );
  }

  Widget _buildBars(double value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (final size in _shape)
          AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            width: 14,
            height: 18 + 92 * size * value,
            margin: const EdgeInsets.symmetric(horizontal: 5),
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(7),
            ),
          ),
      ],
    );
  }
}

class _CallButton extends StatelessWidget {
  const _CallButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        IconButton.filled(
          onPressed: onPressed,
          tooltip: label,
          iconSize: 28,
          style: IconButton.styleFrom(
            backgroundColor: color,
            foregroundColor: Colors.white,
            disabledBackgroundColor: color,
            disabledForegroundColor: Colors.white54,
            fixedSize: const Size.square(66),
          ),
          icon: Icon(icon),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: const TextStyle(color: AppColors.onBrandMuted, fontSize: 13),
        ),
      ],
    );
  }
}

class _TwoChoices extends StatelessWidget {
  const _TwoChoices({
    required this.first,
    required this.second,
    required this.isFirst,
    required this.onChanged,
  });

  final String first;
  final String second;
  final bool isFirst;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        ChoiceChip(
          label: Text(
            first,
            style: TextStyle(color: isFirst ? Colors.white : null),
          ),
          selected: isFirst,
          showCheckmark: false,
          onSelected: (_) => onChanged(true),
        ),
        ChoiceChip(
          label: Text(
            second,
            style: TextStyle(color: !isFirst ? Colors.white : null),
          ),
          selected: !isFirst,
          showCheckmark: false,
          onSelected: (_) => onChanged(false),
        ),
      ],
    );
  }
}
