import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/brand_widgets.dart';
import '../../../../core/widgets/gradient_primary_button.dart';
import '../../../jobs/cubit/saved_jobs_cubit.dart';
import '../../../jobs/presentation/widgets/job_cards.dart';
import '../../../resume_matching/cubit/resume_matching_cubit.dart';
import '../../../resume_matching/models/resume_analysis_model.dart';
import '../../cubit/applications_cubit.dart';
import '../../models/job_application_model.dart';
import '../widgets/application_logo.dart';
import '../widgets/application_status_badge.dart';

/// Application details with an editable application stage.
class ApplicationDetailsPage extends StatelessWidget {
  const ApplicationDetailsPage({
    super.key,
    required this.application,
  });

  final JobApplicationModel application;

  JobApplicationModel _currentApplication(ApplicationsState state) {
    return state.applications.firstWhere(
      (item) => item.id == application.id,
      orElse: () => application,
    );
  }

  /// The full job post when it is still at hand, because the interview
  /// questions come from it, or what the application remembers.
  JobMatchModel _findJob(BuildContext context) {
    final analysis = context.read<ResumeMatchingCubit>().state.analysis;
    final jobs = [
      ...?analysis?.recommendedJobs,
      ...context.read<SavedJobsCubit>().state.savedJobs,
    ];
    return jobs.firstWhere(
      (job) => job.id != null && job.id == application.jobId,
      orElse: () => JobMatchModel(
        id: application.jobId,
        title: application.jobTitle,
        companyType: application.companyType,
        location: application.location,
        workType: application.workType,
        matchPercentage: application.matchPercentage,
        matchReason: '',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final company = companyName(application.companyType);
    final jobTitle = application.jobTitle.isNotEmpty
        ? application.jobTitle
        : strings.tr('وظيفة مرشحة', 'Matched Job');
    final appliedAt = application.appliedAt.toLocal();
    final dateLabel =
        '${appliedAt.year}-${appliedAt.month.toString().padLeft(2, '0')}-${appliedAt.day.toString().padLeft(2, '0')}';

    return Scaffold(
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: plainOverlayStyle(context),
        child: SafeArea(
          bottom: false,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                BrandTopBar(title: strings.tr('تفاصيل الطلب', 'Application')),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: BrandPanel(
                    circleSize: 170,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            ApplicationLogo(
                              application: application,
                              name: company.isEmpty ? jobTitle : company,
                              size: 58,
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    jobTitle,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700,
                                      height: 1.45,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  BlocBuilder<ApplicationsCubit,
                                      ApplicationsState>(
                                    builder: (context, state) =>
                                        ApplicationStatusBadge(
                                      status: _currentApplication(state).status,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        if (application.matchPercentage > 0) ...[
                          Divider(
                            height: 30,
                            color: Colors.white.withValues(alpha: 0.15),
                          ),
                          Row(
                            children: [
                              Text(
                                '${application.matchPercentage}%',
                                textDirection: TextDirection.ltr,
                                style: const TextStyle(
                                  color: AppColors.accent,
                                  fontSize: 32,
                                  fontWeight: FontWeight.w800,
                                  height: 1.2,
                                ),
                              ),
                              const SizedBox(width: 12),
                              MatchBars(
                                percentage: application.matchPercentage,
                                height: 30,
                                activeColor: AppColors.accent,
                                inactiveColor: AppColors.primaryDark,
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Text(
                                  strings.tr(
                                    'توافقك وقت التقديم',
                                    'Your match when you applied',
                                  ),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 13,
                                    height: 1.6,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                BrandPageBody(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Card(
                        margin: EdgeInsets.zero,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          child: Column(
                            children: [
                              if (company.isNotEmpty)
                                _DetailRow(
                                  icon: Icons.business_rounded,
                                  label: strings.tr('الشركة', 'Company'),
                                  value: company,
                                ),
                              if (application.location.isNotEmpty)
                                _DetailRow(
                                  icon: Icons.location_on_outlined,
                                  label: strings.tr('المكان', 'Location'),
                                  value: localizeWorkType(
                                    strings,
                                    application.location,
                                  ),
                                ),
                              if (application.workType.isNotEmpty)
                                _DetailRow(
                                  icon: Icons.schedule_rounded,
                                  label: strings.tr('نوع العمل', 'Work Type'),
                                  value: localizeWorkType(
                                    strings,
                                    application.workType,
                                  ),
                                ),
                              _DetailRow(
                                icon: Icons.event_available_outlined,
                                label:
                                    strings.tr('تاريخ التقديم', 'Applied on'),
                                value: dateLabel,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 22),
                      SectionTitle(
                        strings.tr('وصلت لفين؟', 'Where are you now?'),
                      ),
                      const SizedBox(height: 10),
                      BlocConsumer<ApplicationsCubit, ApplicationsState>(
                        listenWhen: (previous, current) =>
                            previous.status != current.status &&
                            current.status == ApplicationsStateStatus.error,
                        listener: (context, state) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                state.errorMessage ??
                                    strings.tr(
                                      'ما قدرناش نغيّر حالة الطلب.',
                                      'Could not update application status.',
                                    ),
                              ),
                            ),
                          );
                        },
                        builder: (context, state) {
                          final current = _currentApplication(state);
                          // "submitted" is the old name of "applied".
                          final selected =
                              current.status == ApplicationStatus.submitted
                                  ? ApplicationStatus.applied
                                  : current.status;
                          return Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final status in ApplicationStatus.values)
                                if (status != ApplicationStatus.submitted)
                                  ChoiceChip(
                                    showCheckmark: false,
                                    label: Text(
                                      status.localizedLabel(
                                        isArabic: strings.isArabic,
                                      ),
                                      style: TextStyle(
                                        color: status == selected
                                            ? Colors.white
                                            : null,
                                      ),
                                    ),
                                    selected: status == selected,
                                    onSelected: (_) {
                                      if (status == selected) return;
                                      context
                                          .read<ApplicationsCubit>()
                                          .updateStatus(current, status);
                                    },
                                  ),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 24),
                      BlocBuilder<ApplicationsCubit, ApplicationsState>(
                        builder: (context, state) {
                          final status = _currentApplication(state).status;
                          if (status != ApplicationStatus.interview) {
                            return const SizedBox.shrink();
                          }
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: GradientPrimaryButton(
                              label: strings.tr(
                                'اتدرب على المقابلة بالصوت',
                                'Practice the interview by voice',
                              ),
                              isAccent: true,
                              onPressed: () => context.push(
                                AppRoutes.interview,
                                extra: _findJob(context),
                              ),
                            ),
                          );
                        },
                      ),
                      OutlinedButton(
                        onPressed: () => context.pop(),
                        child: Text(
                          strings.tr('ارجع لطلباتي', 'Back to applications'),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Icon(icon, size: 21, color: AppColors.brandInk(context)),
          const SizedBox(width: 12),
          Text(
            label,
            style: TextStyle(color: AppColors.muted(context), fontSize: 13),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
