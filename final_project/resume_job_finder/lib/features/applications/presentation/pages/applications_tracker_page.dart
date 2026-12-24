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
import '../widgets/application_status_badge.dart';

/// 17 — Applications Tracker screen.
class ApplicationsTrackerPage extends StatelessWidget {
  const ApplicationsTrackerPage({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);

    return Scaffold(
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: brandOverlayStyle(context),
        child: Column(
          children: [
            BrandHeader(
              image: BrandImages.personFocused,
              imageHeight: 158,
              imageEnd: -14,
              minHeight: 164,
              child: Padding(
                padding: const EdgeInsetsDirectional.only(top: 18, end: 150),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      strings.tr('طلباتي', 'My Applications'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 27,
                        fontWeight: FontWeight.w800,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      strings.tr(
                        'كل طلب خطوة لقدام',
                        'Every application is a step forward',
                      ),
                      style: const TextStyle(
                        color: AppColors.onBrandMuted,
                        fontSize: 14,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: BlocBuilder<ApplicationsCubit, ApplicationsState>(
                builder: (context, state) {
                  if (state.status == ApplicationsStateStatus.loading) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (state.status == ApplicationsStateStatus.error &&
                      state.applications.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(strings.tr(
                              'تعذر تحميل طلبات التوظيف.',
                              'Could not load applications.',
                            )),
                            const SizedBox(height: 12),
                            OutlinedButton(
                              onPressed: () => context
                                  .read<ApplicationsCubit>()
                                  .loadApplications(),
                              child: Text(
                                  strings.tr('إعادة المحاولة', 'Try Again')),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  final applications = state.applications;

                  if (applications.isEmpty) {
                    return BrandEmptyState(
                      image: BrandImages.personExcited,
                      title: strings.tr(
                        'لا توجد طلبات توظيف بعد',
                        'No Applications Yet',
                      ),
                      action: GradientPrimaryButton(
                        label: strings.tr('استكشاف الوظائف', 'Explore Jobs'),
                        onPressed: () => context.go(AppRoutes.jobs),
                      ),
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 112),
                    itemCount: applications.length,
                    itemBuilder: (context, index) {
                      final application = applications[index];
                      return _ApplicationCard(
                        application: application,
                        onTap: () => context.push(
                          AppRoutes.applicationDetails,
                          extra: application,
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ApplicationCard extends StatelessWidget {
  const _ApplicationCard({required this.application, required this.onTap});

  final JobApplicationModel application;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strings = AppStrings.of(context);
    final date = application.appliedAt.toLocal();
    final dateLabel =
        '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: SizedBox(
                      width: 58,
                      height: 58,
                      child: JobCover(title: application.jobTitle),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          application.jobTitle.isNotEmpty
                              ? application.jobTitle
                              : strings.tr('وظيفة مرشحة', 'Matched Job'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (application.companyType.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            application.companyType,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: AppColors.muted(context),
                            ),
                          ),
                        ],
                        const SizedBox(height: 2),
                        Text(
                          dateLabel,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: AppColors.muted(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  ApplicationStatusBadge(status: application.status),
                ],
              ),
              const SizedBox(height: 14),
              _StatusSteps(status: application.status),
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

  @override
  Widget build(BuildContext context) {
    final colors = AppThemeColors.of(context);
    final reached = switch (status) {
      ApplicationStatus.applied || ApplicationStatus.submitted => 1,
      ApplicationStatus.underReview => 2,
      ApplicationStatus.interview => 3,
      ApplicationStatus.accepted => 4,
      ApplicationStatus.rejected => 0,
    };
    final active = status == ApplicationStatus.accepted
        ? AppColors.accent
        : (AppColors.isDark(context)
            ? const Color(0xFFA988FF)
            : AppColors.primary);

    return ExcludeSemantics(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < 4; i++) ...[
            if (i > 0) const SizedBox(width: 6),
            Expanded(
              child: Container(
                height: 8.0 + 5 * i,
                decoration: BoxDecoration(
                  color: i < reached ? active : colors.border,
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
