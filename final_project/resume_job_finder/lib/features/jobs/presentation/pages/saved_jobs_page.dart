import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/brand_widgets.dart';
import '../../../../core/widgets/gradient_primary_button.dart';
import '../../cubit/saved_jobs_cubit.dart';
import '../widgets/job_cards.dart';

/// 15 — Saved Jobs screen.
class SavedJobsPage extends StatelessWidget {
  const SavedJobsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(strings.tr('الوظائف المحفوظة', 'Saved Jobs'))),
      body: SafeArea(
        child: BlocBuilder<SavedJobsCubit, SavedJobsState>(
          builder: (context, state) {
            if (state.status == SavedJobsStatus.loading) {
              return const Center(child: CircularProgressIndicator());
            }

            if (state.status == SavedJobsStatus.error &&
                state.savedJobs.isEmpty) {
              return BrandEmptyState(
                image: BrandImages.personMobile,
                title: strings.tr(
                  'مش قادرين نحمّل وظائفك المحفوظة',
                  'We could not load your saved jobs',
                ),
                message: strings.tr(
                  'اتأكد من الإنترنت وجرّب تاني.',
                  'Check your connection and try again.',
                ),
                action: GradientPrimaryButton(
                  label: strings.tr('جرّب تاني', 'Try Again'),
                  onPressed: () =>
                      context.read<SavedJobsCubit>().loadSavedJobs(),
                ),
              );
            }

            if (state.savedJobs.isEmpty) {
              return BrandEmptyState(
                image: BrandImages.personHappy,
                title: strings.tr(
                  'لا توجد وظائف محفوظة بعد',
                  'No Saved Jobs Yet',
                ),
                message: strings.tr(
                  'اضغط على أيقونة الحفظ في أي وظيفة للرجوع إليها لاحقًا.',
                  'Tap the bookmark icon on any job to save it for later.',
                ),
                action: GradientPrimaryButton(
                  label: strings.tr('استكشاف الوظائف', 'Explore Jobs'),
                  onPressed: () => context.go(AppRoutes.jobs),
                ),
              );
            }

            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 112),
              children: [
                for (final job in state.savedJobs)
                  JobRowCard(
                    job: job,
                    isSaved: true,
                    onBookmarkTap: () =>
                        context.read<SavedJobsCubit>().toggleSave(job),
                    onTap: () => context.push(AppRoutes.jobDetails, extra: job),
                  ),
                const SizedBox(height: 8),
                Card(
                  margin: EdgeInsets.zero,
                  elevation: 0,
                  color: AppColors.softBlue(context),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Icon(
                          Icons.bookmark_added_outlined,
                          color: AppColors.brandInk(context),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            strings.tr(
                              'احتفظ بالوظائف المهمة في مكان واحد للرجوع إليها في أي وقت.',
                              'Keep important jobs in one place to revisit anytime.',
                            ),
                            style: TextStyle(
                              color: AppColors.softBlueFg(context),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
