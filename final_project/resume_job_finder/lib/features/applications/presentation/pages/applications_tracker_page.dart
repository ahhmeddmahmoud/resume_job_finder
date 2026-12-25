import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/brand_widgets.dart';
import '../../../../core/widgets/gradient_primary_button.dart';
import '../../../jobs/presentation/widgets/job_cards.dart';
import '../../cubit/applications_cubit.dart';
import '../../models/job_application_model.dart';
import '../widgets/application_logo.dart';
import '../widgets/application_status_badge.dart';

/// 17 — Applications Tracker screen.
class ApplicationsTrackerPage extends StatelessWidget {
  const ApplicationsTrackerPage({super.key});

  static String _summary(AppStrings strings, List<JobApplicationModel> items) {
    final interviews = items
        .where((item) => item.status == ApplicationStatus.interview)
        .length;
    return switch (interviews) {
      0 => strings.tr(
          'تابع كل طلب وصل لفين',
          'See how far each application got',
        ),
      1 => strings.tr(
          'عندك مقابلة، جهّز نفسك ليها',
          'You have an interview. Get ready for it',
        ),
      2 => strings.tr(
          'عندك مقابلتين، جهّز نفسك ليهم',
          'You have 2 interviews. Get ready for them',
        ),
      _ => strings.tr(
          'عندك $interviews مقابلات، جهّز نفسك ليهم',
          'You have $interviews interviews. Get ready for them',
        ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);

    return Scaffold(
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: plainOverlayStyle(context),
        child: SafeArea(
          bottom: false,
          child: BlocBuilder<ApplicationsCubit, ApplicationsState>(
            builder: (context, state) {
              if (state.status == ApplicationsStateStatus.loading) {
                return const Center(child: CircularProgressIndicator());
              }

              if (state.status == ApplicationsStateStatus.error &&
                  state.applications.isEmpty) {
                return BrandEmptyState(
                  image: BrandImages.personMobile,
                  title: strings.tr(
                    'مش قادرين نحمّل طلباتك',
                    'We could not load your applications',
                  ),
                  message: strings.tr(
                    'اتأكد من الإنترنت وجرّب تاني.',
                    'Check your connection and try again.',
                  ),
                  action: GradientPrimaryButton(
                    label: strings.tr('جرّب تاني', 'Try Again'),
                    onPressed: () =>
                        context.read<ApplicationsCubit>().loadApplications(),
                  ),
                );
              }

              final applications = state.applications;

              if (applications.isEmpty) {
                return BrandEmptyState(
                  image: BrandImages.personExcited,
                  title: strings.tr(
                    'لسه ما قدّمتش على وظايف',
                    'No applications yet',
                  ),
                  message: strings.tr(
                    'لما تقدّم على وظيفة، هتتابعها من هنا خطوة بخطوة.',
                    'When you apply for a job, you can follow it here step by step.',
                  ),
                  action: GradientPrimaryButton(
                    label: strings.tr('شوف الوظايف', 'See jobs'),
                    onPressed: () => context.go(AppRoutes.jobs),
                  ),
                );
              }

              return ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 124),
                children: [
                  Text(
                    strings.tr('طلباتي', 'My applications'),
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _summary(strings, applications),
                    style: TextStyle(
                      color: AppColors.muted(context),
                      fontSize: 14,
                      height: 1.7,
                    ),
                  ),
                  const SizedBox(height: 6),
                  for (final application in applications)
                    _ApplicationRow(
                      application: application,
                      onTap: () => context.push(
                        AppRoutes.applicationDetails,
                        extra: application,
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _ApplicationRow extends StatelessWidget {
  const _ApplicationRow({required this.application, required this.onTap});

  final JobApplicationModel application;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final date = application.appliedAt.toLocal();
    final dateLabel =
        '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    final company = companyName(application.companyType);
    final title = application.jobTitle.isNotEmpty
        ? application.jobTitle
        : strings.tr('وظيفة مرشحة', 'Matched Job');

    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(color: AppThemeColors.of(context).border),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  ApplicationLogo(
                    application: application,
                    name: company.isEmpty ? title : company,
                  ),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            height: 1.45,
                          ),
                        ),
                        Text(
                          [
                            if (company.isNotEmpty) company,
                            dateLabel,
                            // The mark keeps the date after the name in Arabic.
                          ].join(strings.tr('، \u200F', ', ')),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: AppColors.muted(context),
                            fontSize: 13,
                            height: 1.7,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (application.status == ApplicationStatus.rejected) ...[
                    const SizedBox(width: 8),
                    ApplicationStatusBadge(status: application.status),
                  ],
                ],
              ),
              if (application.status != ApplicationStatus.rejected) ...[
                const SizedBox(height: 12),
                _StatusSteps(status: application.status),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Applied, under review, interview, accepted: one rising step for each.
class _StatusSteps extends StatelessWidget {
  const _StatusSteps({required this.status});

  final ApplicationStatus status;

  static const _stages = [
    ApplicationStatus.applied,
    ApplicationStatus.underReview,
    ApplicationStatus.interview,
    ApplicationStatus.accepted,
  ];

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final colors = AppThemeColors.of(context);
    // "submitted" is the old name of "applied".
    final current =
        status == ApplicationStatus.submitted ? 0 : _stages.indexOf(status);
    final passed =
        AppColors.isDark(context) ? const Color(0xFF8FA9D3) : AppColors.primary;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (final (index, stage) in _stages.indexed) ...[
          if (index > 0) const SizedBox(width: 6),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  height: 8.0 + 5 * index,
                  decoration: BoxDecoration(
                    color: index == current
                        ? AppColors.accent
                        : (index < current ? passed : colors.border),
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                const SizedBox(height: 6),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    stage.localizedLabel(isArabic: strings.isArabic),
                    maxLines: 1,
                    style: TextStyle(
                      color: index == current
                          ? colors.textPrimary
                          : colors.textSecondary,
                      fontSize: 12,
                      fontWeight:
                          index == current ? FontWeight.w700 : FontWeight.w400,
                    ),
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
