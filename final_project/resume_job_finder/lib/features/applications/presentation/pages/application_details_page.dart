import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/brand_widgets.dart';
import '../../../jobs/presentation/widgets/job_cards.dart';
import '../../cubit/applications_cubit.dart';
import '../../models/job_application_model.dart';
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strings = AppStrings.of(context);
    final topInset = MediaQuery.paddingOf(context).top;
    final appliedAt = application.appliedAt.toLocal();
    final dateLabel =
        '${appliedAt.year}-${appliedAt.month.toString().padLeft(2, '0')}-${appliedAt.day.toString().padLeft(2, '0')}';

    return Scaffold(
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: brandOverlayStyle(context),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 250 + topInset,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    JobCover(title: application.jobTitle),
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      height: topInset,
                      child: const ColoredBox(color: AppColors.primary),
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
                    const Positioned(
                      left: 0,
                      right: 0,
                      bottom: -1,
                      child: SheetCap(),
                    ),
                  ],
                ),
              ),
              BrandPageBody(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: BlocBuilder<ApplicationsCubit, ApplicationsState>(
                        builder: (context, state) => ApplicationStatusBadge(
                          status: _currentApplication(state).status,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      application.jobTitle.isNotEmpty
                          ? application.jobTitle
                          : strings.tr('وظيفة مرشحة', 'Matched Job'),
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Card(
                      margin: EdgeInsets.zero,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        child: Column(
                          children: [
                            if (application.companyType.isNotEmpty)
                              _DetailRow(
                                icon: Icons.business_rounded,
                                label: strings.tr('الشركة', 'Company'),
                                value: application.companyType,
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
                              label: strings.tr('تاريخ التقديم', 'Applied on'),
                              value: dateLabel,
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (application.matchPercentage > 0) ...[
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                strings.tr(
                                  'توافقك وقت التقديم',
                                  'Your match when you applied',
                                ),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            MatchBars(
                              percentage: application.matchPercentage,
                              height: 30,
                              activeColor: AppColors.accent,
                              inactiveColor: AppColors.primaryDark,
                            ),
                            const SizedBox(width: 10),
                            Text(
                              '${application.matchPercentage}%',
                              textDirection: TextDirection.ltr,
                              style: const TextStyle(
                                color: AppColors.accent,
                                fontSize: 25,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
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
                                    'تعذر تحديث حالة الطلب.',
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
                    OutlinedButton(
                      onPressed: () => context.pop(),
                      child: Text(
                        strings.tr('العودة للطلبات', 'Back to Applications'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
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
