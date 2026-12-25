import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_status_banner.dart';
import '../../../../core/widgets/brand_widgets.dart';
import '../../../../core/widgets/gradient_primary_button.dart';
import '../../cubit/resume_matching_cubit.dart';
import '../../cubit/resume_matching_state.dart';

/// 11 — CV Analysis Loading screen running the real AI/Local pipeline.
class CvAnalysisLoadingPage extends StatefulWidget {
  const CvAnalysisLoadingPage({super.key});

  @override
  State<CvAnalysisLoadingPage> createState() => _CvAnalysisLoadingPageState();
}

class _CvAnalysisLoadingPageState extends State<CvAnalysisLoadingPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<ResumeMatchingCubit>().runAnalysisPipeline();
      }
    });
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strings = AppStrings.of(context);
    final steps = [
      strings.tr('تجهيز نص السيرة الذاتية', 'Preparing resume text'),
      strings.tr('تحليل المهارات والتخصص', 'Analyzing skills and job track'),
      strings.tr('البحث عن وظائف مناسبة', 'Finding matching jobs'),
      strings.tr('حساب التوافق وحفظ النتائج', 'Matching and saving results'),
    ];

    return Scaffold(
      backgroundColor: AppColors.primary,
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: brandFullScreenOverlayStyle,
        child: SafeArea(
          child: BlocConsumer<ResumeMatchingCubit, ResumeMatchingState>(
            listener: (context, state) {
              if (state.status == ResumeMatchingStatus.loaded &&
                  state.analysis != null) {
                context.go(AppRoutes.cvAnalysisResults);
              }
            },
            builder: (context, state) {
              final pct = state.progressPercent.clamp(0, 100);
              final stageDescription =
                  state.status != ResumeMatchingStatus.loading
                      ? strings.tr(
                          'قد تستغرق العملية لحظات بسيطة...',
                          'This may take a few moments...',
                        )
                      : switch (state.currentStepIndex) {
                          0 => strings.tr(
                              'بنقرا سيرتك سطر سطر.',
                              'Reading your CV line by line.',
                            ),
                          1 => strings.tr(
                              'بنطلّع مهاراتك ونحدد تخصصك.',
                              'Finding your skills and your track.',
                            ),
                          2 => strings.tr(
                              'بندوّرلك على وظائف تليق بيك.',
                              'Looking for jobs that fit you.',
                            ),
                          _ when pct >= 90 => strings.tr(
                              'خلاص، نتيجتك جاهزة تقريبًا.',
                              'Your result is almost ready.',
                            ),
                          _ => strings.tr(
                              'بنحسب نسبة توافقك.',
                              'Calculating your match.',
                            ),
                        };

              return SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      height: 48,
                      child: context.canPop()
                          ? Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: BrandIconButton(
                                icon: Icons.arrow_back_ios_new_rounded,
                                tooltip: strings.tr('رجوع', 'Back'),
                                onPressed: () => context.pop(),
                              ),
                            )
                          : null,
                    ),
                    const SizedBox(height: 8),
                    Center(
                      child: AnimatedBuilder(
                        animation: _pulseController,
                        child: const PersonInCircle(
                          image: BrandImages.personMobile,
                          size: 176,
                        ),
                        builder: (context, child) => Transform.scale(
                          scale: 0.97 + (_pulseController.value * 0.03),
                          child: child,
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),
                    Text(
                      strings.tr(
                        'بنكتشف مهاراتك ونقاط قوتك',
                        'Discovering Your Skills & Strengths',
                      ),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
                      child: Text(
                        stageDescription,
                        key: ValueKey(stageDescription),
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: AppColors.onBrandMuted,
                          height: 1.6,
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        MatchBars(
                          percentage: pct,
                          height: 46,
                          activeColor: AppColors.accent,
                          inactiveColor: AppColors.primaryDark,
                        ),
                        const SizedBox(width: 16),
                        Text(
                          '$pct%',
                          textDirection: TextDirection.ltr,
                          style: const TextStyle(
                            color: AppColors.accent,
                            fontSize: 38,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    for (var i = 0; i < steps.length; i++)
                      _LoadingStep(
                        label: steps[i],
                        isDone: i < state.currentStepIndex ||
                            state.status == ResumeMatchingStatus.loaded,
                        isActive: i == state.currentStepIndex &&
                            state.status == ResumeMatchingStatus.loading,
                      ),
                    if (state.status == ResumeMatchingStatus.error &&
                        state.errorMessage != null) ...[
                      const SizedBox(height: 16),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: AppThemeColors.of(context).surface,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: AppStatusBanner(
                          message: state.errorMessage!,
                          type: BannerType.error,
                        ),
                      ),
                      const SizedBox(height: 14),
                      GradientPrimaryButton(
                        label: strings.tr('إعادة المحاولة', 'Try Again'),
                        isAccent: true,
                        onPressed: () => context
                            .read<ResumeMatchingCubit>()
                            .runAnalysisPipeline(),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _LoadingStep extends StatelessWidget {
  const _LoadingStep({
    required this.label,
    required this.isDone,
    required this.isActive,
  });

  final String label;
  final bool isDone;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final isReached = isDone || isActive;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: isActive ? AppColors.primaryDeep : null,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Icon(
              isDone
                  ? Icons.check_circle_rounded
                  : isActive
                      ? Icons.hourglass_top_rounded
                      : Icons.radio_button_unchecked_rounded,
              size: 21,
              color: isReached ? AppColors.accent : AppColors.onBrandMuted,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  color: isReached ? Colors.white : AppColors.onBrandMuted,
                  fontSize: 14,
                  fontWeight: isReached ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
