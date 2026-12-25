import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_header_bar.dart';
import '../../../../core/widgets/app_status_banner.dart';
import '../../../../core/widgets/brand_widgets.dart';
import '../../../../core/widgets/gradient_primary_button.dart';
import '../../../../core/widgets/skill_chip_badge.dart';
import '../../cubit/resume_matching_cubit.dart';
import '../../cubit/resume_matching_state.dart';

/// 12 — CV Analysis Results screen.
class CvAnalysisResultsPage extends StatelessWidget {
  const CvAnalysisResultsPage({super.key});

  String _ratingHeadline(AppStrings strings, int pct) {
    if (pct >= 85) {
      return strings.tr('برافو!\nتوافق ممتاز', 'Bravo!\nExcellent match');
    }
    if (pct >= 65) {
      return strings.tr('برافو!\nبداية قوية', 'Bravo!\nStrong start');
    }
    return strings.tr('يلا نكبّر\nفرصتك', 'Let us grow\nyour chances');
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);

    return BlocBuilder<ResumeMatchingCubit, ResumeMatchingState>(
      builder: (context, state) {
        final analysis = state.analysis;
        if (analysis == null) {
          return Scaffold(
            appBar: AppHeaderBar(
              title: strings.tr('تحليل السيرة الذاتية', 'Resume Analysis'),
            ),
            body: BrandEmptyState(
              image: BrandImages.personMobile,
              title: strings.tr(
                'لا توجد نتائج تحليل متاحة حاليًا.',
                'No analysis results available yet.',
              ),
              action: GradientPrimaryButton(
                label: strings.tr('رفع سيرة ذاتية', 'Upload Resume'),
                onPressed: () => context.push(AppRoutes.uploadCv),
              ),
            ),
          );
        }

        final pct = analysis.matchPercentage;
        final topJobScore = analysis.recommendedJobs
            .where((job) => job.isRealJob)
            .firstOrNull
            ?.matchPercentage;
        // Only scores that were really measured are shown.
        final scores = <_Score>[
          if (analysis.skillsScore case final score?)
            (label: strings.tr('المهارات', 'Skills'), percent: score),
          if (analysis.experienceScore case final score?)
            (label: strings.tr('الخبرات', 'Experience'), percent: score),
          if (analysis.clarityScore case final score?)
            (label: strings.tr('وضوح السيرة', 'Clarity'), percent: score),
          if (topJobScore != null)
            (
              label: strings.tr('أقرب وظيفة', 'Top job'),
              percent: topJobScore,
            ),
        ];

        return Scaffold(
          body: BrandScrollPage(
            children: [
              BrandHeader(
                image: pct >= 65
                    ? BrandImages.personHappy
                    : BrandImages.personFocused,
                imageHeight: 262,
                imageEnd: -46,
                minHeight: 316,
                withSheetCap: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (context.canPop()) ...[
                          BrandIconButton(
                            icon: Icons.arrow_back_ios_new_rounded,
                            tooltip: strings.tr('رجوع', 'Back'),
                            onPressed: () => context.pop(),
                          ),
                          const SizedBox(width: 12),
                        ],
                        Expanded(
                          child: Text(
                            strings.tr(
                              'تحليل السيرة الذاتية',
                              'Resume Analysis',
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 180),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: AlignmentDirectional.centerStart,
                            child: Text(
                              '$pct%',
                              textDirection: TextDirection.ltr,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 62,
                                fontWeight: FontWeight.w800,
                                height: 1.2,
                              ),
                            ),
                          ),
                          Text(
                            _ratingHeadline(strings, pct),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              height: 1.45,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              BrandPageBody(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      '${analysis.isLocalFallback ? 'Local Analyzer' : 'Gemini AI'} • ${analysis.fileName}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.muted(context),
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 18),
                    if (state.saveWarning) ...[
                      AppStatusBanner(
                        message: strings.tr(
                          'النتيجة ظاهرة على جهازك بس، ما قدرناش نحفظها في حسابك.',
                          'The result is on this device only. We could not save it to your account.',
                        ),
                        type: BannerType.info,
                      ),
                      const SizedBox(height: 18),
                    ],
                    if (scores.length > 1) ...[
                      _ScoreStairs(scores: scores),
                      const SizedBox(height: 24),
                    ],
                    if (analysis.summary.trim().isNotEmpty) ...[
                      SectionTitle(
                        strings.tr('سيرتك في سطرين', 'Your CV in Short'),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        analysis.summary.trim(),
                        style: const TextStyle(height: 1.7),
                      ),
                      const SizedBox(height: 22),
                    ],
                    if (analysis.matchedSkills.isNotEmpty) ...[
                      SectionTitle(strings.tr('مهاراتك', 'Your Skills')),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final skill in analysis.matchedSkills)
                            SkillChipBadge(label: skill, isMatched: true),
                        ],
                      ),
                      const SizedBox(height: 22),
                    ],
                    if (analysis.strengths.isNotEmpty) ...[
                      SectionTitle(strings.tr('نقط قوتك', 'Your Strengths')),
                      const SizedBox(height: 10),
                      for (final strength in analysis.strengths)
                        _StrengthRow(text: strength),
                      const SizedBox(height: 14),
                    ],
                    if (analysis.missingSkills.isNotEmpty) ...[
                      SectionTitle(
                        strings.tr('خطوتك الجاية', 'Your Next Step'),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final skill in analysis.missingSkills)
                            SkillChipBadge(label: skill, isMissing: true),
                        ],
                      ),
                    ],
                    const SizedBox(height: 28),
                    GradientPrimaryButton(
                      label: strings.tr(
                        'عرض الوظائف المناسبة',
                        'View Matching Jobs',
                      ),
                      onPressed: () => context.go(AppRoutes.jobs),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _StrengthRow extends StatelessWidget {
  const _StrengthRow({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.check_circle_rounded,
            size: 20,
            color: AppColors.brandInk(context),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: const TextStyle(height: 1.6))),
        ],
      ),
    );
  }
}

typedef _Score = ({String label, int percent});

/// The scores (two to four) as rising columns, sorted from lowest to highest.
class _ScoreStairs extends StatelessWidget {
  const _ScoreStairs({required this.scores});

  final List<_Score> scores;

  @override
  Widget build(BuildContext context) {
    final sorted = [...scores]..sort((a, b) => a.percent.compareTo(b.percent));
    const colors = [
      Color(0xFFD3DEF0),
      Color(0xFF8FA9D3),
      AppColors.primaryDark,
      AppColors.accent,
    ];

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (var i = 0; i < sorted.length; i++) ...[
          if (i > 0) const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${sorted[i].percent}%',
                  textDirection: TextDirection.ltr,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  height: (sorted[i].percent * 1.05).clamp(18.0, 105.0),
                  decoration: BoxDecoration(
                    // The highest score is always the coral one.
                    color: colors[colors.length - sorted.length + i],
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  sorted[i].label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
