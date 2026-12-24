import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/brand_widgets.dart';
import '../../../../core/widgets/gradient_primary_button.dart';
import '../../../auth/cubit/auth_cubit.dart';
import '../../../auth/cubit/auth_state.dart';
import '../../../jobs/presentation/widgets/job_cards.dart';
import '../../../profile_photo/cubit/profile_photo_cubit.dart';
import '../../../profile_photo/presentation/widgets/user_avatar.dart';
import '../../../resume_matching/cubit/resume_matching_cubit.dart';
import '../../../resume_matching/cubit/resume_matching_state.dart';
import '../../../resume_matching/models/resume_analysis_model.dart';

/// 08 — Home Dashboard.
class HomeDashboardPage extends StatefulWidget {
  const HomeDashboardPage({super.key});

  @override
  State<HomeDashboardPage> createState() => _HomeDashboardPageState();
}

class _HomeDashboardPageState extends State<HomeDashboardPage> {
  String _loadedUid = '';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final uid = context.watch<AuthCubit>().state.user?.uid ?? '';
    if (uid.isNotEmpty && uid != _loadedUid) {
      _loadedUid = uid;
      context.read<ProfilePhotoCubit>().loadPhoto(uid);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);

    return Scaffold(
      body: BlocBuilder<AuthCubit, AuthState>(
        builder: (context, authState) {
          final userName = authState.user?.name.isNotEmpty == true
              ? authState.user!.name
              : strings.tr('مستخدم DEPI', 'DEPI User');

          return BlocBuilder<ResumeMatchingCubit, ResumeMatchingState>(
            builder: (context, cvState) {
              final analysis = cvState.analysis;
              final jobs = analysis?.recommendedJobs ?? const <JobMatchModel>[];
              final missingCount = analysis?.missingSkills.length ?? 0;

              return BrandScrollPage(
                children: [
                  _HomeHero(userName: userName, analysis: analysis),
                  const SizedBox(height: 14),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      children: [
                        Expanded(
                          child: SectionTitle(
                            strings.tr(
                              'وظائف مختارة لك',
                              'Recommended Jobs for You',
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () => context.go(AppRoutes.jobs),
                          child: Text(
                            strings.tr('عرض الكل', 'View All'),
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  if (jobs.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: _NoJobsCard(hasAnalysis: analysis != null),
                    )
                  else
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final (index, job) in jobs.take(5).indexed) ...[
                            if (index > 0) const SizedBox(width: 14),
                            JobPosterCard(
                              job: job,
                              onTap: () => context.push(
                                AppRoutes.jobDetails,
                                extra: job,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 120),
                    child: Column(
                      children: [
                        if (missingCount > 0) ...[
                          _NextStepCard(
                            missingCount: missingCount,
                            matchPercentage: analysis?.matchPercentage ?? 0,
                            onTap: () =>
                                context.push(AppRoutes.cvAnalysisResults),
                          ),
                          const SizedBox(height: 14),
                        ],
                        _CurrentCvStatusCard(
                          analysis: analysis,
                          onManageTap: () =>
                              context.push(AppRoutes.cvManagement),
                          onUploadTap: () => context.push(AppRoutes.uploadCv),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _HomeHero extends StatelessWidget {
  const _HomeHero({required this.userName, required this.analysis});

  final String userName;
  final ResumeAnalysisModel? analysis;

  String _headline(AppStrings strings, int percentage) {
    if (percentage >= 80) return strings.tr('إنت جاهز!', 'You are ready!');
    if (percentage >= 50) return strings.tr('قربت توصل!', 'Almost there!');
    return strings.tr('يلا نكبّر فرصتك!', 'Let us grow your chances!');
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final data = analysis;
    final firstName = userName.trim().split(RegExp(r'\s+')).first;

    return BrandHeader(
      image: BrandImages.personReady,
      imageHeight: 232,
      imageEnd: -36,
      minHeight: 316,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const BrandLogo(),
              BlocBuilder<ProfilePhotoCubit, ProfilePhotoState>(
                builder: (context, photoState) {
                  return UserAvatar(
                    photoPath: photoState.photoPath,
                    displayName: userName,
                    size: 44,
                    cacheVersion: photoState.version,
                    onTap: () => context.go(AppRoutes.profile),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 18),
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 158),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  strings.tr('أهلاً $firstName،', 'Hi $firstName,'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  data == null
                      ? strings.tr(
                          'خطوتك الجاية من هنا',
                          'Your next step starts here',
                        )
                      : _headline(strings, data.matchPercentage),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 23,
                    fontWeight: FontWeight.w800,
                    height: 1.45,
                  ),
                ),
                if (data != null) ...[
                  const SizedBox(height: 4),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: Row(
                      children: [
                        Text(
                          '${data.matchPercentage}%',
                          textDirection: TextDirection.ltr,
                          style: const TextStyle(
                            color: AppColors.accent,
                            fontSize: 42,
                            fontWeight: FontWeight.w800,
                            height: 1.25,
                          ),
                        ),
                        const SizedBox(width: 12),
                        MatchBars(
                          percentage: data.matchPercentage,
                          height: 34,
                          activeColor: AppColors.accent,
                          inactiveColor: AppColors.primaryDark,
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 4),
                Text(
                  data == null
                      ? strings.tr(
                          'ارفع سيرتك ونوصلك للوظيفة اللي تليق بيك.',
                          'Upload your CV and we will find the job that fits you.',
                        )
                      : strings.tr(
                          'مهاراتك: ${data.matchedSkills.length} • وظائفك: ${data.recommendedJobs.length}',
                          'Skills: ${data.matchedSkills.length} • Jobs: ${data.recommendedJobs.length}',
                        ),
                  style: const TextStyle(
                    color: AppColors.onBrandMuted,
                    fontSize: 13,
                    height: 1.6,
                  ),
                ),
                const SizedBox(height: 14),
                GradientPrimaryButton(
                  label: data == null
                      ? strings.tr('ارفع سيرتك', 'Upload CV')
                      : strings.tr('شوف وظائفك', 'See your jobs'),
                  isAccent: true,
                  onPressed: () => data == null
                      ? context.push(AppRoutes.uploadCv)
                      : context.go(AppRoutes.jobs),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NoJobsCard extends StatelessWidget {
  const _NoJobsCard({required this.hasAnalysis});

  final bool hasAnalysis;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strings = AppStrings.of(context);

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Image.asset(
            BrandImages.jobTeam,
            height: 130,
            fit: BoxFit.cover,
            excludeFromSemantics: true,
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              hasAnalysis
                  ? strings.tr(
                      'مفيش وظائف مناسبة دلوقتي. حدّث سيرتك أو تفضيلاتك وجرّب تاني.',
                      'No matching jobs right now. Update your CV or preferences and try again.',
                    )
                  : strings.tr(
                      'ارفع سيرتك الذاتية (PDF) لعرض الوظائف المرشحة ونسبة التوافق.',
                      'Upload your PDF resume to see matched jobs and match scores.',
                    ),
              style: theme.textTheme.bodyMedium?.copyWith(height: 1.6),
            ),
          ),
        ],
      ),
    );
  }
}

class _NextStepCard extends StatelessWidget {
  const _NextStepCard({
    required this.missingCount,
    required this.matchPercentage,
    required this.onTap,
  });

  final int missingCount;
  final int matchPercentage;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return Material(
      color: AppColors.accent,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              MatchBars(
                percentage: matchPercentage,
                height: 30,
                activeColor: AppColors.ink,
                inactiveColor: const Color(0xFFFFF0C7),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      strings.tr(
                        'مهارات تزوّد فرصتك: $missingCount',
                        'Skills to boost your chances: $missingCount',
                      ),
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      strings.tr(
                        'اعرفهم وارفع نسبتك',
                        'See them and raise your score',
                      ),
                      style:
                          const TextStyle(color: AppColors.ink, fontSize: 12),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: AppColors.ink),
            ],
          ),
        ),
      ),
    );
  }
}

class _CurrentCvStatusCard extends StatelessWidget {
  const _CurrentCvStatusCard({
    required this.analysis,
    required this.onManageTap,
    required this.onUploadTap,
  });

  final ResumeAnalysisModel? analysis;
  final VoidCallback onManageTap;
  final VoidCallback onUploadTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strings = AppStrings.of(context);
    final hasCv = analysis != null;

    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: hasCv ? onManageTap : onUploadTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: hasCv
                      ? AppColors.softGreen(context)
                      : AppColors.softBlue(context),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  hasCv ? Icons.description_rounded : Icons.note_add_outlined,
                  color: hasCv
                      ? AppThemeColors.of(context).success
                      : AppColors.brandInk(context),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      hasCv
                          ? strings.tr(
                              'تم تحليل سيرتك بنجاح',
                              'Resume Analyzed Successfully',
                            )
                          : strings.tr(
                              'لم يتم رفع سيرة ذاتية بعد',
                              'No Resume Uploaded Yet',
                            ),
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      hasCv
                          ? analysis!.fileName
                          : strings.tr(
                              'اضغط هنا لاختيار ملف PDF وبدء التحليل',
                              'Tap here to pick a PDF file and start analysis',
                            ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color:
                            theme.colorScheme.onSurface.withValues(alpha: 0.65),
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.45),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
