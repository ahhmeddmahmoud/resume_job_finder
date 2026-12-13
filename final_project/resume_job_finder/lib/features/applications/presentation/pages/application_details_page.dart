import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_header_bar.dart';
import '../../models/job_application_model.dart';
import '../../cubit/applications_cubit.dart';

/// Application details with an editable application-stage tracker.
class ApplicationDetailsPage extends StatelessWidget {
  const ApplicationDetailsPage({
    super.key,
    required this.application,
  });

  final JobApplicationModel application;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strings = AppStrings.of(context);
    final appliedAt = application.appliedAt.toLocal();
    final dateLabel =
        '${appliedAt.year}-${appliedAt.month.toString().padLeft(2, '0')}-${appliedAt.day.toString().padLeft(2, '0')}';

    return Scaffold(
      appBar: AppHeaderBar(
        title: strings.tr('تفاصيل طلب التوظيف', 'Application Details'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: AppColors.softBlue(context),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.work_outline_rounded,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              application.jobTitle,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              [
                                application.companyType,
                                application.location,
                                application.workType,
                              ].where((value) => value.isNotEmpty).join(' • '),
                              style: theme.textTheme.bodySmall,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              strings.tr(
                                'تاريخ التقديم: $dateLabel',
                                'Applied: $dateLabel',
                              ),
                              style: theme.textTheme.labelMedium,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                strings.tr('حالة الطلب', 'Application Status'),
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              BlocBuilder<ApplicationsCubit, ApplicationsState>(
                builder: (context, state) {
                  final current = state.applications.firstWhere(
                    (item) => item.id == application.id,
                    orElse: () => application,
                  );
                  return DropdownButtonFormField<ApplicationStatus>(
                    initialValue: current.status,
                    items: ApplicationStatus.values
                        .map((status) => DropdownMenuItem(
                              value: status,
                              child: Text(status.localizedLabel(
                                isArabic: strings.isArabic,
                              )),
                            ))
                        .toList(),
                    onChanged: (status) {
                      if (status != null) {
                        context.read<ApplicationsCubit>().updateStatus(
                              current,
                              status,
                            );
                      }
                    },
                  );
                },
              ),
              const Spacer(),
              OutlinedButton(
                onPressed: () => context.pop(),
                child: Text(
                  strings.tr('العودة للطلبات', 'Back to Applications'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
