import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/brand_widgets.dart';
import '../../../../core/widgets/gradient_primary_button.dart';
import '../../../auth/cubit/auth_cubit.dart';
import '../../../resume_matching/models/resume_analysis_model.dart';
import '../widgets/job_cards.dart';

/// 16 — Apply Confirmation screen.
class ApplyConfirmationPage extends StatelessWidget {
  const ApplyConfirmationPage({
    super.key,
    required this.job,
  });

  final JobMatchModel job;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strings = AppStrings.of(context);
    final userName =
        context.watch<AuthCubit>().state.user?.name.split(' ').first ??
            strings.tr('بطل', 'there');

    return Scaffold(
      body: BrandScrollPage(
        children: [
          BrandHeader(
            withSheetCap: true,
            child: Column(
              children: [
                if (context.canPop())
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: BrandIconButton(
                      icon: Icons.arrow_back_ios_new_rounded,
                      tooltip: strings.tr('رجوع', 'Back'),
                      onPressed: () => context.pop(),
                    ),
                  ),
                const PersonInCircle(image: BrandImages.personHappy, size: 196),
                const SizedBox(height: 18),
                Text(
                  strings.tr('برافو يا $userName!', 'Well done, $userName!'),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  strings.tr(
                    'ضفنا الوظيفة لطلباتك. إحنا ما بعتناش طلب للشركة، فلو لسه ما قدّمتش استخدم رابط التقديم.',
                    'The job is in your tracker. We did not send an application to the company, so use the application link if you have not applied yet.',
                  ),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: AppColors.onBrandMuted,
                  ),
                ),
              ],
            ),
          ),
          BrandPageBody(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: SizedBox(
                            width: 72,
                            height: 72,
                            child: JobCover(
                              title: job.title,
                              logoUrl: job.logoUrl,
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                job.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  height: 1.4,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                jobMetaLine(strings, job),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: AppColors.muted(context),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                GradientPrimaryButton(
                  label: strings.tr('متابعة طلباتي', 'Track My Applications'),
                  isAccent: true,
                  onPressed: () => context.go(AppRoutes.applications),
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () => context.go(AppRoutes.jobs),
                  child: Text(
                    strings.tr('استكشاف وظائف أخرى', 'Explore More Jobs'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
