import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/routing/app_routes.dart';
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
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: plainOverlayStyle(context),
        child: SafeArea(
          bottom: false,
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
                    'مش قادرين نحمّل وظايفك المحفوظة',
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
                    'لسه ما حفظتش وظايف',
                    'No Saved Jobs Yet',
                  ),
                  message: strings.tr(
                    'دوس على علامة الحفظ في أي وظيفة، وهتلاقيها هنا.',
                    'Tap the bookmark icon on any job to save it for later.',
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
                    strings.tr('المحفوظة', 'Saved jobs'),
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 4),
                  for (final job in state.savedJobs)
                    JobRowCard(
                      job: job,
                      isSaved: true,
                      onBookmarkTap: () =>
                          context.read<SavedJobsCubit>().toggleSave(job),
                      onTap: () =>
                          context.push(AppRoutes.jobDetails, extra: job),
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
