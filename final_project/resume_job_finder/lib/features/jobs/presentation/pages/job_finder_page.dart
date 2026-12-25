import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:resume_job_finder/features/jobs/presentation/widgets/jobs_loading_skeleton.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_status_banner.dart';
import '../../../../core/widgets/brand_widgets.dart';
import '../../../../core/widgets/gradient_primary_button.dart';
import '../../../resume_matching/cubit/resume_matching_cubit.dart';
import '../../../resume_matching/cubit/resume_matching_state.dart';
import '../../../resume_matching/models/resume_analysis_model.dart';
import '../../cubit/saved_jobs_cubit.dart';
import '../widgets/job_cards.dart';

/// 13 — Job Finder screen with search, filter chips, sort indicator, and bookmark toggle.
class JobFinderPage extends StatefulWidget {
  const JobFinderPage({super.key});

  @override
  State<JobFinderPage> createState() => _JobFinderPageState();
}

class _JobFinderPageState extends State<JobFinderPage> {
  final _searchController = TextEditingController();
  String _selectedFilter = _allFilter;
  bool _isRetrying = false;

  static const _allFilter = 'all';
  static const _experienceFilter = 'experience';
  static const _remoteFilter = 'remote';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool _isRemote(JobMatchModel job) =>
      job.isRemote ||
      job.workType.toLowerCase().contains('remote') ||
      job.workType.contains('عن بعد') ||
      job.location.toLowerCase().contains('remote');

  /// Filters come from the jobs themselves, so they suit every field.
  List<({String key, String label})> _filtersFor(
    AppStrings strings,
    List<JobMatchModel> jobs,
  ) {
    final needMore = jobs.where((job) => job.missingExperienceYears > 0).length;
    final workTypes = <String>{
      for (final job in jobs)
        if (job.workType.isNotEmpty && job.workType.toLowerCase() != 'remote')
          localizeWorkType(strings, job.workType),
    };
    return [
      (key: _allFilter, label: strings.tr('الكل', 'All')),
      if (needMore > 0 && needMore < jobs.length)
        (
          key: _experienceFilter,
          label: strings.tr('مناسبة لخبرتك', 'Fits your experience'),
        ),
      if (jobs.any(_isRemote))
        (key: _remoteFilter, label: strings.tr('عن بُعد', 'Remote')),
      if (workTypes.length > 1)
        for (final label in workTypes.take(4)) (key: label, label: label),
    ];
  }

  Future<void> _retry() async {
    setState(() => _isRetrying = true);
    await context.read<ResumeMatchingCubit>().refreshJobs();
    if (mounted) setState(() => _isRetrying = false);
  }

  List<JobMatchModel> _applyFilters(
    AppStrings strings,
    List<JobMatchModel> jobs,
    String filter,
  ) {
    final query = _searchController.text.trim().toLowerCase();
    return jobs.where((job) {
      final matchesQuery = query.isEmpty ||
          job.title.toLowerCase().contains(query) ||
          job.companyType.toLowerCase().contains(query) ||
          job.location.toLowerCase().contains(query);

      final matchesFilter = switch (filter) {
        _allFilter => true,
        _experienceFilter => job.missingExperienceYears == 0,
        _remoteFilter => _isRemote(job),
        _ => localizeWorkType(strings, job.workType) == filter,
      };

      return matchesQuery && matchesFilter;
    }).toList()
      ..sort(
        (a, b) => (b.matchPercentage ?? -1).compareTo(a.matchPercentage ?? -1),
      );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strings = AppStrings.of(context);

    return Scaffold(
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value:
            theme.appBarTheme.systemOverlayStyle ?? SystemUiOverlayStyle.dark,
        child: SafeArea(
          bottom: false,
          child: BlocBuilder<ResumeMatchingCubit, ResumeMatchingState>(
            builder: (context, cvState) {
              if (cvState.isLoading) {
                return const JobsLoadingSkeleton();
              }

              final allJobs = cvState.analysis?.recommendedJobs ?? const [];
              if (allJobs.isEmpty && cvState.analysis != null) {
                return BrandEmptyState(
                  image: BrandImages.personMobile,
                  title: strings.tr(
                    'مفيش وظائف دلوقتي',
                    'No Jobs Right Now',
                  ),
                  message: cvState.errorMessage ??
                      strings.tr(
                        'ما لقيناش وظائف منشورة قريبة منك. جرّب مدينة أو مسمى تاني من التفضيلات.',
                        'No jobs are posted near you. Try another city or job title in your preferences.',
                      ),
                  action: GradientPrimaryButton(
                    label: strings.tr('دوّر تاني', 'Search Again'),
                    isLoading: _isRetrying,
                    onPressed: _retry,
                  ),
                );
              }
              if (allJobs.isEmpty) {
                return BrandEmptyState(
                  image: BrandImages.personMobile,
                  title: strings.tr(
                    'لا توجد وظائف مطابقة بعد',
                    'No Matching Jobs Yet',
                  ),
                  message: strings.tr(
                    'ارفع سيرتك الذاتية (PDF) ليعرض التطبيق الوظائف المناسبة مرتبة حسب نسبة التوافق.',
                    'Upload your PDF resume to view jobs sorted by match percentage.',
                  ),
                  action: GradientPrimaryButton(
                    label: strings.tr('رفع السيرة الذاتية', 'Upload Resume'),
                    onPressed: () => context.push(AppRoutes.uploadCv),
                  ),
                );
              }

              final filters = _filtersFor(strings, allJobs);
              // A refresh can remove the filter that was selected.
              final selectedFilter =
                  filters.any((filter) => filter.key == _selectedFilter)
                      ? _selectedFilter
                      : _allFilter;
              final filteredJobs =
                  _applyFilters(strings, allJobs, selectedFilter);
              final hasScores =
                  allJobs.any((job) => job.matchPercentage != null);
              final liveJobCount = allJobs.where((job) => job.isRealJob).length;
              final showFeatured = selectedFilter == _allFilter &&
                  _searchController.text.trim().isEmpty;

              return BlocBuilder<SavedJobsCubit, SavedJobsState>(
                builder: (context, savedState) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
                        child: Text(
                          strings.tr(
                            'فين خطوتك الجاية؟',
                            'Where is your next step?',
                          ),
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      if (cvState.errorMessage != null)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                          child: AppStatusBanner(
                            message: cvState.errorMessage!,
                            type: BannerType.info,
                          ),
                        ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: TextField(
                          controller: _searchController,
                          onChanged: (_) => setState(() {}),
                          decoration: InputDecoration(
                            hintText: strings.tr(
                              'ابحث عن وظيفة أو شركة...',
                              'Search job title or company...',
                            ),
                            prefixIcon: const Icon(Icons.search_rounded),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsetsDirectional.only(
                          start: 20,
                          end: 20,
                        ),
                        child: Row(
                          children: filters.map((filter) {
                            final isSelected = selectedFilter == filter.key;
                            return Padding(
                              padding: const EdgeInsetsDirectional.only(end: 8),
                              child: ChoiceChip(
                                label: Text(
                                  filter.label,
                                  style: TextStyle(
                                    color: isSelected ? Colors.white : null,
                                  ),
                                ),
                                showCheckmark: false,
                                selected: isSelected,
                                onSelected: (_) => setState(
                                  () => _selectedFilter = filter.key,
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 10, 20, 8),
                        child: Text(
                          hasScores
                              ? strings.tr(
                                  'مرتبة حسب أعلى توافق (${filteredJobs.length})',
                                  'Sorted by highest match (${filteredJobs.length})',
                                )
                              : strings.tr(
                                  'ما لحقناش نحسب توافقك. اسحب لتحت وجرّب تاني.',
                                  'We could not calculate your match. Pull down to try again.',
                                ),
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppColors.brandInk(context),
                          ),
                        ),
                      ),
                      Padding(
                        padding:
                            const EdgeInsetsDirectional.fromSTEB(20, 0, 20, 8),
                        child: Text(
                          liveJobCount > 0
                              ? strings.tr(
                                  'المصدر: وظائف جلبها JSearch ($liveJobCount)',
                                  'Source: jobs fetched from JSearch ($liveJobCount)',
                                )
                              : strings.tr(
                                  'المصدر: وظائف محلية تجريبية؛ البحث المباشر غير متاح حاليًا.',
                                  'Source: local sample jobs; live search is currently unavailable.',
                                ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: liveJobCount > 0
                                ? AppThemeColors.of(context).success
                                : AppThemeColors.of(context).warning,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Expanded(
                        child: filteredJobs.isEmpty
                            ? Center(
                                child: Text(
                                  strings.tr(
                                    'لا توجد نتائج مطابقة لبحثك.',
                                    'No jobs match your search.',
                                  ),
                                  style: theme.textTheme.bodyMedium,
                                ),
                              )
                            : RefreshIndicator(
                                onRefresh: () => context
                                    .read<ResumeMatchingCubit>()
                                    .refreshJobs(),
                                child: ListView.builder(
                                  physics:
                                      const AlwaysScrollableScrollPhysics(),
                                  padding: const EdgeInsets.fromLTRB(
                                    20,
                                    4,
                                    20,
                                    112,
                                  ),
                                  itemCount: filteredJobs.length,
                                  itemBuilder: (context, index) {
                                    final job = filteredJobs[index];
                                    final isSaved = savedState.isSaved(job);
                                    void onBookmarkTap() => context
                                        .read<SavedJobsCubit>()
                                        .toggleSave(job);
                                    void onTap() => context.push(
                                          AppRoutes.jobDetails,
                                          extra: job,
                                        );

                                    if (index == 0 && showFeatured) {
                                      return JobFeaturedCard(
                                        job: job,
                                        isSaved: isSaved,
                                        onBookmarkTap: onBookmarkTap,
                                        onTap: onTap,
                                      );
                                    }
                                    return JobRowCard(
                                      job: job,
                                      isSaved: isSaved,
                                      onBookmarkTap: onBookmarkTap,
                                      onTap: onTap,
                                    );
                                  },
                                ),
                              ),
                      ),
                    ],
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}
