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
import '../../../applications/cubit/applications_cubit.dart';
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
      return strings.tr('قريبة من سيرتك', 'Close to your CV');
    }
    return strings.tr(
      'لسه ناقصك حاجات مهمة فيها',
      'It asks for more than your CV shows',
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
            'ما قدرناش نسجّل طلبك. جرّب تاني.',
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
            'الإعلان من غير رابط تقديم. قدّم من موقع الشركة نفسها.',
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
            'مش قادرين نفتح رابط التقديم.',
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
          'قدّمت على الوظيفة دي؟',
          'Did you apply for this job?',
        )),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(strings.tr('لا', 'No')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(strings.tr('أيوه، قدّمت', 'Yes, Applied')),
          ),
        ],
      ),
    );
  }

  /// Why the score is what it is, in one sentence.
  String _reason(AppStrings strings) {
    final requiredYears = job.requiredExperienceYears;
    if (requiredYears != null && job.missingExperienceYears > 0) {
      final years = strings.experienceYears(requiredYears);
      return strings.tr(
        'محتاجة خبرة حوالي $years، وده نزّل النسبة.',
        'It asks for about $years of experience, which lowers the match.',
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
      'محسوبة من مهارات سيرتك وخبرتك.',
      'Based on the skills and experience in your CV.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final description = job.description?.trim() ?? '';
    final hasScore = job.matchPercentage != null;

    return Scaffold(
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: plainOverlayStyle(context),
        child: SafeArea(
          child: Column(
            children: [
              BrandTopBar(
                title: strings.tr('تفاصيل الوظيفة', 'Job details'),
                trailing: BlocBuilder<SavedJobsCubit, SavedJobsState>(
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
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _JobPanel(
                        job: job,
                        title: _matchTitle(strings, job.matchPercentage),
                        reason: _reason(strings),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (hasScore && job.matchedSkills.isNotEmpty) ...[
                              const SizedBox(height: 20),
                              SectionTitle(
                                strings.tr('موجود في سيرتك', 'In your CV'),
                              ),
                              for (final skill in job.matchedSkills)
                                _RequirementRow(label: skill, isMet: true),
                            ],
                            if (job.missingSkills.isNotEmpty) ...[
                              const SizedBox(height: 20),
                              SectionTitle(
                                strings.tr('ناقصك', 'Missing from your CV'),
                              ),
                              for (final skill in job.missingSkills)
                                _RequirementRow(label: skill, isMet: false),
                            ],
                            if (description.isNotEmpty) ...[
                              const SizedBox(height: 22),
                              SectionTitle(
                                strings.tr('عن الوظيفة', 'About the job'),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                description,
                                textDirection: _directionOf(description),
                                style: const TextStyle(
                                  fontSize: 14,
                                  height: 1.8,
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
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: BlocBuilder<ApplicationsCubit, ApplicationsState>(
                  builder: (context, appState) {
                    final alreadyApplied = appState.hasAppliedTo(job);
                    if (alreadyApplied) {
                      return OutlinedButton.icon(
                        onPressed: () => context.go(AppRoutes.applications),
                        icon: const Icon(Icons.check_rounded, size: 20),
                        label: Text(
                          strings.tr(
                            'قدّمت عليها، تابع طلبك',
                            'Applied. Follow it',
                          ),
                        ),
                      );
                    }
                    return GradientPrimaryButton(
                      label: strings.tr('قدّم على الوظيفة', 'Apply now'),
                      isAccent: true,
                      isLoading:
                          appState.status == ApplicationsStateStatus.submitting,
                      onPressed: () => _handleApplyPressed(context, strings),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Company, title and match on the navy panel.
class _JobPanel extends StatelessWidget {
  const _JobPanel({
    required this.job,
    required this.title,
    required this.reason,
  });

  final JobMatchModel job;
  final String title;
  final String reason;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final company = companyName(job.companyType);
    final meta = jobMetaLine(strings, job);
    final percentage = job.matchPercentage;

    return BrandPanel(
      circleSize: 180,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CompanyTile(
                name: company.isEmpty ? job.title : company,
                logoUrl: job.logoUrl,
                size: 58,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      job.title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        height: 1.45,
                      ),
                    ),
                    if (meta.isNotEmpty)
                      Text(
                        meta,
                        style: const TextStyle(
                          color: AppColors.onBrandMuted,
                          fontSize: 13,
                          height: 1.7,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          Divider(height: 30, color: Colors.white.withValues(alpha: 0.15)),
          Row(
            children: [
              if (percentage != null) ...[
                Text(
                  '$percentage%',
                  textDirection: TextDirection.ltr,
                  style: const TextStyle(
                    color: AppColors.accent,
                    fontSize: 40,
                    fontWeight: FontWeight.w800,
                    height: 1.2,
                  ),
                ),
                const SizedBox(width: 12),
                MatchBars(
                  percentage: percentage,
                  height: 36,
                  activeColor: AppColors.accent,
                  inactiveColor: AppColors.primaryDark,
                ),
                const SizedBox(width: 14),
              ],
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    height: 1.6,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            reason,
            style: const TextStyle(
              color: AppColors.onBrandMuted,
              fontSize: 13,
              height: 1.65,
            ),
          ),
        ],
      ),
    );
  }
}

/// One thing the job asks for, met or missing.
class _RequirementRow extends StatelessWidget {
  const _RequirementRow({required this.label, required this.isMet});

  final String label;
  final bool isMet;

  static final _arabic = RegExp(r'[\u0600-\u06FF]');

  @override
  Widget build(BuildContext context) {
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    return Container(
      constraints: const BoxConstraints(minHeight: 46),
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: AppThemeColors.of(context).border),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: isMet ? AppColors.panel(context) : AppColors.accent,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              isMet ? Icons.check_rounded : Icons.add_rounded,
              size: 17,
              color: isMet ? Colors.white : AppColors.primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              // Keeps "C++" from turning into "++C" on Arabic screens.
              textDirection: _arabic.hasMatch(label)
                  ? TextDirection.rtl
                  : TextDirection.ltr,
              textAlign: isRtl ? TextAlign.right : TextAlign.left,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
