import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_header_bar.dart';
import '../../../../core/widgets/app_status_banner.dart';
import '../../../../core/widgets/circular_match_indicator.dart';
import '../../../../core/widgets/gradient_primary_button.dart';
import '../../../../core/widgets/skill_chip_badge.dart';
import '../../cubit/resume_matching_cubit.dart';
import '../../cubit/resume_matching_state.dart';

/// 12 — CV Analysis Results screen.
class CvAnalysisResultsPage extends StatelessWidget {
  const CvAnalysisResultsPage({super.key});

  String _ratingHeadline(AppStrings strings, int pct) {
    if (pct >= 85) return strings.tr('توافق ممتاز', 'Excellent Match');
    if (pct >= 65) return strings.tr('بداية مهنية قوية', 'Strong Career Fit');
    return strings.tr('فرصة جيدة للتطوير', 'Good Room to Grow');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strings = AppStrings.of(context);

    return Scaffold(
      appBar: AppHeaderBar(
        title: strings.tr('تحليل السيرة الذاتية', 'Resume Analysis'),
      ),
      body: SafeArea(
        child: BlocBuilder<ResumeMatchingCubit, ResumeMatchingState>(
          builder: (context, state) {
            final analysis = state.analysis;
            if (analysis == null) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        strings.tr(
                          'لا توجد نتائج تحليل متاحة حاليًا.',
                          'No analysis results available yet.',
                        ),
                      ),
                      const SizedBox(height: 16),
                      GradientPrimaryButton(
                        label: strings.tr('رفع سيرة ذاتية', 'Upload Resume'),
                        onPressed: () => context.push(AppRoutes.uploadCv),
                      ),
                    ],
                  ),
                ),
              );
            }

            final pct = analysis.matchPercentage;
            final topJobMatch = analysis.recommendedJobs.isNotEmpty
                ? analysis.recommendedJobs.first.matchPercentage
                : null;

            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (state.saveWarning) ...[
                    AppStatusBanner(
                      message: strings.tr(
                        'تعذر حفظ التحليل في السحابة. ما زالت النتيجة ظاهرة على هذا الجهاز.',
                        'The analysis could not be saved to the cloud. It is still available on this device.',
                      ),
                      type: BannerType.info,
                    ),
                    const SizedBox(height: 14),
                  ],
                  if (analysis.summary.trim().isNotEmpty) ...[
                    _TextSectionCard(
                      title: strings.tr('ملخص سيرتك الذاتية', 'Resume Summary'),
                      body: analysis.summary.trim(),
                    ),
                    const SizedBox(height: 16),
                  ],
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Row(
                        children: [
                          CircularMatchIndicator(
                            percentage: pct,
                            size: 86,
                            subtitle: strings.tr('توافق', 'Match'),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.softBlue(context),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    analysis.isLocalFallback
                                        ? 'Local Analyzer'
                                        : 'Gemini AI',
                                    style: TextStyle(
                                      color: AppColors.softBlueFg(context),
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  _ratingHeadline(strings, pct),
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  analysis.fileName,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurface
                                        .withValues(alpha: 0.7),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    strings.tr(
                      'المهارات المستخرجة والمتطابقة',
                      'Extracted & Matched Skills',
                    ),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: analysis.matchedSkills
                            .map((s) =>
                                SkillChipBadge(label: s, isMatched: true))
                            .toList(),
                      ),
                    ),
                  ),
                  if (analysis.strengths.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    Text(
                      strings.tr('نقاط القوة', 'Strengths'),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: analysis.strengths
                              .map((strength) => Padding(
                                    padding: const EdgeInsets.only(bottom: 8),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Icon(Icons.check_circle_outline,
                                            color: AppColors.success, size: 18),
                                        const SizedBox(width: 8),
                                        Expanded(child: Text(strength)),
                                      ],
                                    ),
                                  ))
                              .toList(),
                        ),
                      ),
                    ),
                  ],
                  if (analysis.missingSkills.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    Text(
                      strings.tr(
                        'المهارات الناقصة والمقترحة',
                        'Missing & Suggested Skills',
                      ),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: analysis.missingSkills
                              .map(
                                (s) =>
                                    SkillChipBadge(label: s, isMissing: true),
                              )
                              .toList(),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                  Text(
                    strings.tr('تفاصيل تقييم السيرة', 'Resume Score Breakdown'),
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: theme.colorScheme.onSurface,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          _EvalInfoRow(
                            label: strings.tr('التوافق العام', 'Overall Match'),
                            value: '$pct%',
                          ),
                          if (topJobMatch != null) ...[
                            const SizedBox(height: 12),
                            _EvalInfoRow(
                              label: strings.tr(
                                'أفضل توافق وظيفي',
                                'Top Job Match',
                              ),
                              value: '$topJobMatch%',
                            ),
                          ],
                          const SizedBox(height: 12),
                          _EvalInfoRow(
                            label: strings.tr(
                                'المهارات المتطابقة', 'Matched Skills'),
                            value: strings.tr(
                              '${analysis.matchedSkills.length} مهارات',
                              '${analysis.matchedSkills.length} skills',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  GradientPrimaryButton(
                    label: strings.tr(
                      'عرض الوظائف المناسبة',
                      'View Matching Jobs',
                    ),
                    trailingIcon: Icons.arrow_forward_rounded,
                    onPressed: () => context.go(AppRoutes.jobs),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _TextSectionCard extends StatelessWidget {
  const _TextSectionCard({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title,
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Text(body, style: const TextStyle(height: 1.5)),
          ),
        ),
      ],
    );
  }
}

class _EvalInfoRow extends StatelessWidget {
  const _EvalInfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            maxLines: 2,
            softWrap: true,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurface,
              fontWeight: FontWeight.w800,
              height: 1.25,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            maxLines: 2,
            textAlign: TextAlign.start,
            style: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w900,
              color: AppColors.softBlueFg(context),
              height: 1.2,
            ),
          ),
        ),
      ],
    );
  }
}
