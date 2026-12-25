import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/brand_widgets.dart';
import '../../../../core/widgets/gradient_primary_button.dart';
import '../../../../core/widgets/skill_chip_badge.dart';
import '../../../applications/cubit/applications_cubit.dart';
import '../../../resume_matching/cubit/resume_matching_cubit.dart';
import '../../../resume_matching/models/resume_analysis_model.dart';
import '../../cubit/saved_jobs_cubit.dart';
import '../widgets/job_cards.dart';

/// 14 — Job Details & Match screen.
class JobDetailsPage extends StatelessWidget {
  const JobDetailsPage({
    super.key,
    required this.job,
  });

  final JobMatchModel job;

  /// Job posts keep their own reading direction, whatever the app language is.
  TextDirection _directionOf(String text) {
    final arabic = RegExp(r'[\u0600-\u06FF]').allMatches(text).length;
    final latin = RegExp(r'[A-Za-z]').allMatches(text).length;
    return arabic >= latin ? TextDirection.rtl : TextDirection.ltr;
  }

  String _matchTitle(AppStrings strings, int? pct) {
    if (pct == null) {
      return strings.tr(
        'ما قدرناش نحسب التوافق',
        'We could not calculate the match',
      );
    }
    if (job.missingExperienceYears > 0 && pct >= 50) {
      return strings.tr(
        'قريبة منك، بس محتاجة خبرة أكتر',
        'Close, but it needs more experience',
      );
    }
    if (pct >= 80) {
      return strings.tr('الوظيفة دي ليك', 'This job is for you');
    }
    if (pct >= 50) {
      return strings.tr('توافق جيد مع الوظيفة', 'Good Job Match');
    }
    return strings.tr(
      'توافق مبدئي — يحتاج تطوير مهارات',
      'Initial Match — Needs Upskilling',
    );
  }

  Future<void> _handleApplyPressed(
    BuildContext context,
    AppStrings strings,
  ) async {
    await _launchApplyLinkIfAvailable(context, strings);
    if (!context.mounted) return;

    final didApply = await _showAppliedConfirmationDialog(context, strings);
    if (!context.mounted || didApply != true) return;

    final created = await context.read<ApplicationsCubit>().applyToJob(job);
    if (!context.mounted) return;
    if (created == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(strings.tr(
            'تعذر تسجيل طلبك. حاول مرة أخرى.',
            'Could not record your application. Please try again.',
          )),
        ),
      );
      return;
    }
    if (context.read<ApplicationsCubit>().state.status ==
        ApplicationsStateStatus.alreadyApplied) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(strings.tr(
            'قدّمت على الوظيفة دي قبل كده.',
            'You already applied for this job.',
          )),
        ),
      );
      return;
    }
    context.push(AppRoutes.applyConfirmation, extra: job);
  }

  Future<void> _launchApplyLinkIfAvailable(
    BuildContext context,
    AppStrings strings,
  ) async {
    final applyUrl = job.applyUrl?.trim() ?? '';
    if (applyUrl.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(strings.tr(
            'لا يوجد رابط تقديم مباشر لهذه الوظيفة. يمكنك التقديم يدويًا من موقع الشركة.',
            'No direct application link is available. You can apply manually on the company website.',
          )),
        ),
      );
      return;
    }

    final uri = Uri.tryParse(applyUrl);
    final isWebUrl =
        uri != null && (uri.scheme == 'https' || uri.scheme == 'http');
    var launched = false;
    if (isWebUrl) {
      try {
        launched = await launchUrl(
          uri,
          mode: LaunchMode.externalApplication,
        );
      } catch (_) {
        launched = false;
      }
    }
    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(strings.tr(
            'تعذر فتح رابط التقديم.',
            'Could not open the application link.',
          )),
        ),
      );
    }
  }

  Future<bool?> _showAppliedConfirmationDialog(
    BuildContext context,
    AppStrings strings,
  ) {
    return showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(strings.tr(
          'هل قدمت على هذه الوظيفة؟',
          'Did you apply for this job?',
        )),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(strings.tr('لا', 'No')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(strings.tr('نعم، قدمت', 'Yes, Applied')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strings = AppStrings.of(context);
    final hasAnalysis =
        context.watch<ResumeMatchingCubit>().state.analysis != null;
    final matchedSkills = job.matchedSkills;
    final locationLabel = job.isRemote &&
            (job.location.isEmpty || job.location.toLowerCase() == 'remote')
        ? strings.tr('عن بُعد', 'Remote')
        : localizeWorkType(strings, job.location);

    final topInset = MediaQuery.paddingOf(context).top;

    return Scaffold(
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: brandOverlayStyle(context),
        child: Column(
          children: [
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _JobPhotoHeader(job: job, topInset: topInset),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  job.title,
                                  style:
                                      theme.textTheme.headlineSmall?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    height: 1.4,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  [
                                    job.companyType,
                                    locationLabel,
                                    localizeWorkType(strings, job.workType),
                                  ].where((e) => e.isNotEmpty).join(' • '),
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: AppColors.muted(context),
                                  ),
                                ),
                                const SizedBox(height: 18),
                                _MatchSummaryCard(
                                  job: job,
                                  matchTitle:
                                      _matchTitle(strings, job.matchPercentage),
                                ),
                                if (job.matchPercentage != null) ...[
                                  const SizedBox(height: 20),
                                  SectionTitle(
                                    strings.tr(
                                      'مهاراتك المطلوبة هنا',
                                      'Your Skills That Match',
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                ],
                                if (job.matchPercentage == null)
                                  const SizedBox.shrink()
                                else if (matchedSkills.isEmpty)
                                  Text(
                                    hasAnalysis
                                        ? strings.tr(
                                            'الإعلان ما ذكرش مهارات موجودة في سيرتك.',
                                            'The posting does not mention skills from your resume.',
                                          )
                                        : strings.tr(
                                            'ارفع سيرتك الذاتية لعرض المهارات المتطابقة.',
                                            'Upload your resume to see matched skills.',
                                          ),
                                  )
                                else
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                      for (final skill in matchedSkills.take(6))
                                        SkillChipBadge(
                                            label: skill, isMatched: true),
                                    ],
                                  ),
                                if (job.missingSkills.isNotEmpty) ...[
                                  const SizedBox(height: 20),
                                  SectionTitle(
                                    strings.tr(
                                      'اتعلمهم وزوّد فرصتك',
                                      'Learn These to Boost Your Chances',
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                      for (final skill in job.missingSkills)
                                        SkillChipBadge(
                                            label: skill, isMissing: true),
                                    ],
                                  ),
                                ],
                                if (job.description?.trim().isNotEmpty ==
                                    true) ...[
                                  const SizedBox(height: 20),
                                  SectionTitle(
                                    strings.tr(
                                        'وصف الوظيفة', 'Job Description'),
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    job.description!.trim(),
                                    textDirection:
                                        _directionOf(job.description!),
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      height: 1.7,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Keeps the status bar readable when the page is scrolled.
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: topInset,
                    child: const ColoredBox(color: AppColors.primary),
                  ),
                ],
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                child: BlocBuilder<ApplicationsCubit, ApplicationsState>(
                  builder: (context, appState) {
                    final alreadyApplied = appState.hasAppliedTo(job);
                    return GradientPrimaryButton(
                      label: alreadyApplied
                          ? strings.tr('تم التقديم', 'Already Applied')
                          : strings.tr('قدّم على الوظيفة', 'Apply Now'),
                      isAccent: true,
                      isLoading:
                          appState.status == ApplicationsStateStatus.submitting,
                      onPressed: alreadyApplied
                          ? null
                          : () => _handleApplyPressed(context, strings),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _JobPhotoHeader extends StatelessWidget {
  const _JobPhotoHeader({required this.job, required this.topInset});

  final JobMatchModel job;
  final double topInset;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);

    return SizedBox(
      height: 270 + topInset,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ExcludeSemantics(
            child: Image.asset(jobCoverImage(job.title), fit: BoxFit.cover),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: topInset + 40,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.ink.withValues(alpha: 0.6),
                    AppColors.ink.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
          PositionedDirectional(
            top: topInset + 10,
            start: 20,
            child: BrandIconButton(
              icon: Icons.arrow_back_ios_new_rounded,
              tooltip: strings.tr('رجوع', 'Back'),
              onPressed: () => context.pop(),
            ),
          ),
          PositionedDirectional(
            top: topInset + 10,
            end: 20,
            child: BlocBuilder<SavedJobsCubit, SavedJobsState>(
              builder: (context, savedState) {
                final isSaved = savedState.isSaved(job);
                return BrandIconButton(
                  icon: isSaved
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_border_rounded,
                  tooltip: isSaved
                      ? strings.tr('إزالة من المحفوظة', 'Remove from saved')
                      : strings.tr('حفظ الوظيفة', 'Save job'),
                  onPressed: () =>
                      context.read<SavedJobsCubit>().toggleSave(job),
                );
              },
            ),
          ),
          if (job.logoUrl != null && job.logoUrl!.isNotEmpty)
            PositionedDirectional(
              start: 24,
              bottom: 44,
              child: Container(
                width: 64,
                height: 64,
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Image.network(
                  job.logoUrl!,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => const Icon(
                    Icons.business_rounded,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ),
          const Positioned(left: 0, right: 0, bottom: -1, child: SheetCap()),
        ],
      ),
    );
  }
}

class _MatchSummaryCard extends StatelessWidget {
  const _MatchSummaryCard({
    required this.job,
    required this.matchTitle,
  });

  final JobMatchModel job;
  final String matchTitle;

  String _matchReason(AppStrings strings) {
    final requiredYears = job.requiredExperienceYears;
    if (requiredYears != null && job.missingExperienceYears > 0) {
      final years = strings.experienceYears(requiredYears);
      return strings.tr(
        'الوظيفة محتاجة خبرة حوالي $years، وعشان كده النسبة أقل.',
        'It asks for about $years of experience, so the match is lower.',
      );
    }
    if (job.matchReason.isNotEmpty) return job.matchReason;
    if (job.matchPercentage == null) {
      return strings.tr(
        'اقرا وصف الوظيفة تحت وقرر بنفسك.',
        'Read the description below and decide for yourself.',
      );
    }
    return strings.tr(
      'مطابقة بناءً على مهارات سيرتك وخبرتك.',
      'Matched based on your resume skills and experience.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final percentage = job.matchPercentage;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(26),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  matchTitle,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _matchReason(strings),
                  style: const TextStyle(
                    color: AppColors.onBrandMuted,
                    fontSize: 13,
                    height: 1.55,
                  ),
                ),
              ],
            ),
          ),
          if (percentage != null) ...[
            const SizedBox(width: 14),
            Column(
              children: [
                MatchBars(
                  percentage: percentage,
                  height: 34,
                  activeColor: AppColors.accent,
                  inactiveColor: AppColors.primaryDark,
                ),
                const SizedBox(height: 4),
                Text(
                  '$percentage%',
                  textDirection: TextDirection.ltr,
                  style: const TextStyle(
                    color: AppColors.accent,
                    fontSize: 27,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
