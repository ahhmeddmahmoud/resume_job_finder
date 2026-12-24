import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/brand_widgets.dart';
import '../../cubit/splash_cubit.dart';
import '../../cubit/splash_state.dart';

class SplashPage extends StatelessWidget {
  const SplashPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<SplashCubit>()..checkAppEntry(),
      child: const _SplashView(),
    );
  }
}

class _SplashView extends StatelessWidget {
  const _SplashView();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return BlocListener<SplashCubit, SplashState>(
      listener: (context, state) {
        switch (state.destination) {
          case SplashDestination.onboarding:
            context.go(AppRoutes.onboarding);
          case SplashDestination.login:
            context.go(AppRoutes.login);
          case SplashDestination.careerPreferences:
            context.go(AppRoutes.careerPreferences);
          case SplashDestination.home:
            context.go(AppRoutes.home);
          case SplashDestination.none:
            break;
        }
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: brandFullScreenOverlayStyle,
        child: Scaffold(
          backgroundColor: AppColors.primary,
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: SizedBox(
                width: double.infinity,
                child: Column(
                  children: [
                    const Spacer(),
                    const BrandLogo(size: 160, showName: false),
                    const SizedBox(height: 24),
                    const Text(
                      'JobMatch',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 38,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      AppStrings.of(context).tr(
                        'خطوتك الجاية تبدأ من هنا',
                        'Your next step starts here',
                      ),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: AppColors.onBrandMuted,
                      ),
                    ),
                    const Spacer(),
                    SizedBox(
                      width: 110,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: const LinearProgressIndicator(
                          minHeight: 5,
                          backgroundColor: AppColors.primaryDark,
                          valueColor:
                              AlwaysStoppedAnimation<Color>(AppColors.accent),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
