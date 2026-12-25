import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/brand_widgets.dart';
import '../../../../core/widgets/gradient_primary_button.dart';
import '../../../../core/widgets/settings_quick_actions.dart';
import '../../../../core/widgets/skill_chip_badge.dart';
import '../../cubit/onboarding_cubit.dart';
import '../../cubit/onboarding_state.dart';

class OnboardingPage extends StatelessWidget {
  const OnboardingPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<OnboardingCubit>(),
      child: const _OnboardingView(),
    );
  }
}

class _OnboardingView extends StatefulWidget {
  const _OnboardingView();

  @override
  State<_OnboardingView> createState() => _OnboardingViewState();
}

class _OnboardingViewState extends State<_OnboardingView> {
  late final PageController _pageController;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strings = AppStrings.of(context);

    final titles = [
      strings.onboardingTitle1,
      strings.onboardingTitle2,
      strings.onboardingTitle3,
    ];
    final descriptions = [
      strings.onboardingDesc1,
      strings.onboardingDesc2,
      strings.onboardingDesc3,
    ];

    return BlocConsumer<OnboardingCubit, OnboardingState>(
      listener: (context, state) {
        if (state.isCompleted) {
          context.go(AppRoutes.login);
        }
      },
      builder: (context, state) {
        return Scaffold(
          backgroundColor: AppColors.primary,
          body: AnnotatedRegion<SystemUiOverlayStyle>(
            value: brandFullScreenOverlayStyle,
            child: SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const SettingsQuickActions(color: Colors.white),
                        if (!state.isLastPage)
                          TextButton(
                            onPressed: state.isSaving
                                ? null
                                : () => context
                                    .read<OnboardingCubit>()
                                    .completeOnboarding(),
                            child: Text(
                              strings.skip,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          )
                        else
                          const SizedBox(width: 48),
                      ],
                    ),
                  ),
                  Expanded(
                    child: PageView.builder(
                      controller: _pageController,
                      itemCount: 3,
                      onPageChanged: (index) =>
                          context.read<OnboardingCubit>().onPageChanged(index),
                      itemBuilder: (_, index) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 28),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(
                                child: FittedBox(
                                  child: _OnboardingIllustration(index: index),
                                ),
                              ),
                              const SizedBox(height: 24),
                              Text(
                                titles[index],
                                style: theme.textTheme.headlineSmall?.copyWith(
                                  color: Colors.white,
                                  fontSize: 27,
                                  height: 1.45,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                descriptions[index],
                                style: theme.textTheme.bodyLarge?.copyWith(
                                  height: 1.7,
                                  color: AppColors.onBrandMuted,
                                ),
                              ),
                              const SizedBox(height: 12),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 8, 24, 28),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(3, (index) {
                            final isActive = index == state.currentPage;
                            return AnimatedContainer(
                              duration: const Duration(milliseconds: 250),
                              margin: const EdgeInsets.symmetric(horizontal: 4),
                              height: 8,
                              width: isActive ? 28 : 8,
                              decoration: BoxDecoration(
                                color: isActive
                                    ? AppColors.accent
                                    : AppColors.primaryDark,
                                borderRadius: BorderRadius.circular(12),
                              ),
                            );
                          }),
                        ),
                        const SizedBox(height: 24),
                        GradientPrimaryButton(
                          label: state.isLastPage
                              ? strings.getStarted
                              : strings.next,
                          isAccent: true,
                          isLoading: state.isSaving,
                          onPressed: () {
                            if (state.isLastPage) {
                              context
                                  .read<OnboardingCubit>()
                                  .completeOnboarding();
                            } else {
                              _pageController.nextPage(
                                duration: const Duration(milliseconds: 300),
                                curve: Curves.easeInOut,
                              );
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _OnboardingIllustration extends StatelessWidget {
  const _OnboardingIllustration({required this.index});

  final int index;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);

    if (index == 0) return const _PeopleStairs();

    if (index == 1) {
      return SizedBox(
        width: 340,
        height: 340,
        child: Stack(
          alignment: Alignment.bottomCenter,
          children: [
            const PersonInCircle(
              image: BrandImages.personFocused,
              size: 262,
            ),
            PositionedDirectional(
              top: 70,
              start: 0,
              child: SkillChipBadge(
                label: strings.tr('التواصل', 'Communication'),
              ),
            ),
            const PositionedDirectional(
              top: 40,
              end: 0,
              child: SkillChipBadge(label: 'Excel'),
            ),
            PositionedDirectional(
              bottom: 66,
              start: 0,
              child: SkillChipBadge(
                label: strings.tr('إدارة الوقت', 'Time management'),
              ),
            ),
            PositionedDirectional(
              bottom: 36,
              end: 6,
              child: SkillChipBadge(
                label: strings.tr('اللغة الإنجليزية', 'English'),
                isMissing: true,
              ),
            ),
          ],
        ),
      );
    }

    return SizedBox(
      width: 340,
      height: 360,
      child: Stack(
        alignment: Alignment.topCenter,
        children: [
          const PersonInCircle(image: BrandImages.personHappy, size: 262),
          Positioned(
            left: 12,
            right: 12,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          strings.tr('محاسب مالي', 'Financial Accountant'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.ink,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          strings.tr(
                            'القاهرة • دوام كامل',
                            'Cairo • Full-time',
                          ),
                          style: const TextStyle(
                            color: AppColors.lightTextSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const MatchBars(
                    percentage: 92,
                    height: 28,
                    activeColor: AppColors.primary,
                    inactiveColor: Color(0xFFD3DEF0),
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    '92%',
                    textDirection: TextDirection.ltr,
                    style: TextStyle(
                      color: AppColors.primary,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Three people standing on rising steps.
class _PeopleStairs extends StatelessWidget {
  const _PeopleStairs();

  @override
  Widget build(BuildContext context) {
    return const ExcludeSemantics(
      child: SizedBox(
        width: 346,
        height: 366,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            _PersonStep(
              image: BrandImages.personFocused,
              color: AppColors.primaryDark,
              stepHeight: 56,
              alignmentX: -0.15,
            ),
            SizedBox(width: 8),
            _PersonStep(
              image: BrandImages.personHappy,
              color: Colors.white,
              stepHeight: 108,
              alignmentX: -0.05,
            ),
            SizedBox(width: 8),
            _PersonStep(
              image: BrandImages.personReady,
              color: AppColors.accent,
              stepHeight: 160,
              alignmentX: 0.15,
            ),
          ],
        ),
      ),
    );
  }
}

class _PersonStep extends StatelessWidget {
  const _PersonStep({
    required this.image,
    required this.color,
    required this.stepHeight,
    required this.alignmentX,
  });

  final String image;
  final Color color;
  final double stepHeight;
  final double alignmentX;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 110,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 110,
            height: 198,
            child: Stack(
              children: [
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: 158,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(26),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      bottom: Radius.circular(26),
                    ),
                    child: Image.asset(
                      image,
                      fit: BoxFit.cover,
                      alignment: Alignment(alignmentX, -1),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Container(
            height: stepHeight,
            decoration: BoxDecoration(
              color: AppColors.primaryDeep,
              borderRadius: BorderRadius.circular(26),
            ),
          ),
        ],
      ),
    );
  }
}
