import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/brand_widgets.dart';
import '../../../auth/cubit/auth_cubit.dart';
import '../../../auth/cubit/auth_state.dart';
import '../../../jobs/presentation/widgets/job_cards.dart';
import '../../../profile_photo/cubit/profile_photo_cubit.dart';
import '../../../profile_photo/presentation/widgets/user_avatar.dart';
import '../../../resume_matching/cubit/resume_matching_cubit.dart';
import '../../../resume_matching/cubit/resume_matching_state.dart';
import '../../../resume_matching/models/resume_analysis_model.dart';

/// Home: CV score, the next thing to learn and the closest jobs.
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
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: plainOverlayStyle(context),
        child: SafeArea(
          bottom: false,
          child: BlocBuilder<AuthCubit, AuthState>(
            builder: (context, authState) {
              return BlocBuilder<ResumeMatchingCubit, ResumeMatchingState>(
                builder: (context, cvState) {
                  final analysis = cvState.analysis;
                  final jobs =
                      analysis?.recommendedJobs ?? const <JobMatchModel>[];
                  final tip = analysis == null
                      ? null
                      : _NextSkill.from(analysis, strings);

                  return SingleChildScrollView(
                    padding: const EdgeInsets.only(top: 8, bottom: 124),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _TopRow(userName: authState.user?.name ?? ''),
                        const SizedBox(height: 10),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: _ScoreCard(analysis: analysis),
                        ),
                        if (analysis != null) _ScoreBreakdown(analysis),
                        const SizedBox(height: 14),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (tip != null) ...[
                                _NextSkillTile(tip: tip),
                                const SizedBox(height: 8),
                              ],
                              _JobsTitle(showAll: jobs.isNotEmpty),
                              if (jobs.isEmpty)
                                _NoJobsNote(hasAnalysis: analysis != null)
                              else
                                for (final job in jobs.take(5))
                                  JobRowCard(
                                    job: job,
                                    onTap: () => context.push(
                                      AppRoutes.jobDetails,
                                      extra: job,
                                    ),
                                  ),
                            ],
                          ),
                        ),
                      ],
                    ),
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

class _TopRow extends StatelessWidget {
  const _TopRow({required this.userName});

  final String userName;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    // "DEPI User" is the placeholder saved for accounts without a name.
    final name = userName.trim() == 'DEPI User' ? '' : userName.trim();
    final firstName = name.split(RegExp(r'\s+')).first;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          BlocBuilder<ProfilePhotoCubit, ProfilePhotoState>(
            builder: (context, photoState) {
              return UserAvatar(
                photoPath: photoState.photoPath,
                displayName: name,
                size: 44,
                cacheVersion: photoState.version,
                onTap: () => context.go(AppRoutes.profile),
              );
            },
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              firstName.isEmpty
                  ? strings.tr('أهلًا بيك', 'Hello')
                  : strings.tr('أهلًا يا $firstName', 'Hello, $firstName'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
            ),
          ),
          const Text(
            'JobMatch',
            textDirection: TextDirection.ltr,
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

/// Navy card with a person rising above its top edge.
class _ScoreCard extends StatelessWidget {
  const _ScoreCard({required this.analysis});

  final ResumeAnalysisModel? analysis;

  /// Points to the lowest of the scores that were really measured.
  static String _focusLine(AppStrings strings, ResumeAnalysisModel data) {
    final scores = <(int, String)>[
      if (data.experienceScore case final score?)
        (score, strings.tr('ركّز على الخبرة', 'Focus on experience')),
      if (data.skillsScore case final score?)
        (score, strings.tr('ركّز على المهارات', 'Focus on skills')),
      if (data.clarityScore case final score?)
        (score, strings.tr('ركّز على ترتيبها', 'Focus on clarity')),
    ]..sort((a, b) => a.$1.compareTo(b.$1));
    if (scores.isEmpty) return '';
    if (scores.first.$1 >= 80) {
      return strings.tr('قوية من كل ناحية', 'Strong all round');
    }
    return scores.first.$2;
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final data = analysis;
    final focus = data == null ? '' : _focusLine(strings, data);

    return LayoutBuilder(
      builder: (context, constraints) {
        final personWidth = (constraints.maxWidth * 0.55).clamp(150.0, 210.0);
        final personHeight = personWidth * 1.18;

        return Stack(
          children: [
            Positioned.fill(
              top: 48,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(30),
                child: ColoredBox(
                  color: AppColors.panel(context),
                  child: Stack(
                    children: [
                      PositionedDirectional(
                        end: -30,
                        bottom: -64,
                        child: Container(
                          width: personWidth + 20,
                          height: personWidth + 20,
                          decoration: BoxDecoration(
                            color: AppColors.isDark(context)
                                ? const Color(0xFF27437A)
                                : AppColors.primaryDeep,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            PositionedDirectional(
              end: 0,
              bottom: 0,
              width: personWidth,
              height: personHeight,
              child: ExcludeSemantics(
                child: ClipRRect(
                  borderRadius: const BorderRadiusDirectional.only(
                    bottomEnd: Radius.circular(30),
                  ),
                  child: Stack(
                    children: [
                      PositionedDirectional(
                        end: -personWidth * 0.12,
                        bottom: 0,
                        child: Image.asset(
                          BrandImages.personReady,
                          height: personHeight,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsetsDirectional.fromSTEB(
                20,
                66,
                personWidth - 6,
                18,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: personHeight - 76),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      data == null
                          ? strings.tr('ابدأ من سيرتك', 'Start with your CV')
                          : strings.tr('قوة سيرتك', 'CV strength'),
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: data == null ? 20 : 15,
                        fontWeight:
                            data == null ? FontWeight.w700 : FontWeight.w500,
                        height: 1.5,
                      ),
                    ),
                    if (data != null)
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(
                          '${data.matchPercentage}%',
                          textDirection: TextDirection.ltr,
                          style: const TextStyle(
                            color: AppColors.accent,
                            fontSize: 58,
                            fontWeight: FontWeight.w800,
                            height: 1.15,
                          ),
                        ),
                      ),
                    if (data == null || focus.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          data == null
                              ? strings.tr(
                                  'وشوف الوظايف الأقرب ليك',
                                  'and see your closest jobs',
                                )
                              : focus,
                          style: const TextStyle(
                            color: AppColors.onBrandMuted,
                            fontSize: 13,
                            height: 1.6,
                          ),
                        ),
                      ),
                    const SizedBox(height: 10),
                    _CoralButton(
                      label: data == null
                          ? strings.tr('ارفع سيرتك', 'Upload CV')
                          : strings.tr('شوف التحليل', 'See analysis'),
                      onPressed: () => context.push(
                        data == null
                            ? AppRoutes.uploadCv
                            : AppRoutes.cvAnalysisResults,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _CoralButton extends StatelessWidget {
  const _CoralButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.accent,
      borderRadius: BorderRadius.circular(15),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(15),
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          alignment: Alignment.center,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              style: const TextStyle(
                color: AppColors.primary,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Clarity, skills and experience. Only scores that were measured are shown.
class _ScoreBreakdown extends StatelessWidget {
  const _ScoreBreakdown(this.analysis);

  final ResumeAnalysisModel analysis;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final scores = <(String, int)>[
      if (analysis.clarityScore case final score?)
        (strings.tr('الوضوح', 'Clarity'), score),
      if (analysis.skillsScore case final score?)
        (strings.tr('المهارات', 'Skills'), score),
      if (analysis.experienceScore case final score?)
        (strings.tr('الخبرة', 'Experience'), score),
    ];
    if (scores.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 16, 12, 0),
      child: IntrinsicHeight(
        child: Row(
          children: [
            for (final (index, (label, score)) in scores.indexed) ...[
              if (index > 0)
                VerticalDivider(
                  width: 1,
                  color: AppThemeColors.of(context).border,
                ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '$score%',
                              textDirection: TextDirection.ltr,
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                height: 1.3,
                              ),
                            ),
                            Text(
                              label,
                              style: TextStyle(
                                color: AppColors.muted(context),
                                fontSize: 13,
                                height: 1.5,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(width: 9),
                        MatchBars(percentage: score, height: 28),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// The missing skill that the closest jobs ask for most.
class _NextSkill {
  const _NextSkill({required this.name, required this.reason});

  final String name;
  final String reason;

  static _NextSkill? from(ResumeAnalysisModel analysis, AppStrings strings) {
    final closest = analysis.recommendedJobs.take(3).toList();
    final counts = <String, int>{};
    final names = <String, String>{};
    for (final job in closest) {
      final inJob = <String>{};
      for (final skill in job.missingSkills) {
        final name = skill.trim();
        final key = name.toLowerCase();
        if (key.isEmpty || !inJob.add(key)) continue;
        counts[key] = (counts[key] ?? 0) + 1;
        names.putIfAbsent(key, () => name);
      }
    }

    String? best;
    for (final key in counts.keys) {
      if (best == null || counts[key]! > counts[best]!) best = key;
    }
    if (best != null && counts[best]! > 1) {
      final count = counts[best];
      return _NextSkill(
        name: names[best]!,
        reason: strings.tr(
          'مطلوبة في $count من أقرب ${closest.length} وظايف ليك',
          'Asked for in $count of your closest ${closest.length} jobs',
        ),
      );
    }
    if (analysis.missingSkills.isEmpty) return null;
    return _NextSkill(
      name: analysis.missingSkills.first,
      reason: strings.tr('مش موجودة في سيرتك', 'Not in your CV yet'),
    );
  }
}

class _NextSkillTile extends StatelessWidget {
  const _NextSkillTile({required this.tip});

  final _NextSkill tip;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final isDark = AppColors.isDark(context);
    final foreground =
        isDark ? const Color(0xFFFFD9CC) : const Color(0xFF5E2310);

    return Material(
      color: isDark ? const Color(0xFF3A2430) : AppColors.softAmberBg,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: () => context.push(AppRoutes.cvAnalysisResults),
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      // The marks keep names such as "C++" in the right order.
                      strings.tr(
                        'ابدأ بـ \u2068${tip.name}\u2069',
                        'Start with ${tip.name}',
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: foreground,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        height: 1.55,
                      ),
                    ),
                    Text(
                      tip.reason,
                      style: TextStyle(
                        color: foreground,
                        fontSize: 13,
                        height: 1.6,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.chevron_right_rounded, color: foreground),
            ],
          ),
        ),
      ),
    );
  }
}

class _JobsTitle extends StatelessWidget {
  const _JobsTitle({required this.showAll});

  final bool showAll;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Row(
        children: [
          Expanded(
            child: SectionTitle(
              strings.tr('أقرب وظايف ليك', 'Your closest jobs'),
            ),
          ),
          if (showAll)
            TextButton(
              onPressed: () => context.go(AppRoutes.jobs),
              child: Text(
                strings.tr('عرض الكل', 'See all'),
                style: TextStyle(
                  color: AppColors.brandInk(context),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _NoJobsNote extends StatelessWidget {
  const _NoJobsNote({required this.hasAnalysis});

  final bool hasAnalysis;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          hasAnalysis
              ? strings.tr(
                  'مفيش وظايف مناسبة دلوقتي. غيّر المسمى أو المدينة في تفضيلاتك وجرّب تاني.',
                  'No matching jobs right now. Change the job title or city in your preferences and try again.',
                )
              : strings.tr(
                  'لما ترفع سيرتك، هتلاقي هنا الوظايف مرتبة من الأقرب ليك.',
                  'Once you upload your CV, jobs appear here, closest first.',
                ),
          style: TextStyle(
            color: AppColors.muted(context),
            fontSize: 14,
            height: 1.7,
          ),
        ),
        if (hasAnalysis)
          TextButton(
            onPressed: () => context.push(
              AppRoutes.careerPreferences,
              extra: true,
            ),
            style: TextButton.styleFrom(padding: EdgeInsets.zero),
            child: Text(
              strings.tr('عدّل تفضيلاتك', 'Edit preferences'),
              style: TextStyle(
                color: AppColors.brandInk(context),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
      ],
    );
  }
}
