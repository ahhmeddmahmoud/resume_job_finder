import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/settings/app_settings_cubit.dart';
import '../../../../core/settings/app_settings_state.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/brand_widgets.dart';
import '../../../../core/widgets/section_tile_card.dart';
import '../../../auth/cubit/auth_cubit.dart';

/// 21 — Settings screen (Theme, Language, Privacy, Password, Sign Out).
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);

    return Scaffold(
      body: BlocBuilder<AppSettingsCubit, AppSettingsState>(
        builder: (context, settings) {
          final isDark = settings.themeMode == ThemeMode.dark;
          final isArabic = settings.locale.languageCode == 'ar';
          final hasPassword = FirebaseAuth.instance.currentUser?.providerData
                  .any((info) =>
                      info.providerId == EmailAuthProvider.PROVIDER_ID) ??
              false;

          return BrandScrollPage(
            children: [
              BrandPageHeader(
                title: strings.tr('الإعدادات', 'Settings'),
                subtitle: strings.tr(
                  'خلّي التطبيق على ذوقك',
                  'Make the app yours',
                ),
                image: BrandImages.personMobile,
              ),
              BrandPageBody(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SectionTitle(strings.tr('المظهر', 'Appearance')),
                    const SizedBox(height: 10),
                    Card(
                      margin: EdgeInsets.zero,
                      clipBehavior: Clip.antiAlias,
                      child: SwitchListTile(
                        secondary: Icon(
                          Icons.dark_mode_outlined,
                          color: AppColors.brandInk(context),
                        ),
                        title: Text(
                          strings.tr('وضع العرض', 'Display Mode'),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          isDark
                              ? strings.tr('داكن', 'Dark')
                              : strings.tr('فاتح', 'Light'),
                        ),
                        value: isDark,
                        onChanged: (_) =>
                            context.read<AppSettingsCubit>().toggleTheme(),
                      ),
                    ),
                    const SizedBox(height: 18),
                    SectionTitle(strings.tr('اللغة', 'Language')),
                    const SizedBox(height: 10),
                    Card(
                      margin: EdgeInsets.zero,
                      child: ListTile(
                        leading: Icon(
                          Icons.language_rounded,
                          color: AppColors.brandInk(context),
                        ),
                        title: Text(
                          strings.tr('لغة التطبيق', 'App Language'),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(isArabic ? 'العربية' : 'English'),
                        trailing: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor:
                                AppThemeColors.of(context).chipBackground,
                            foregroundColor:
                                AppThemeColors.of(context).chipForeground,
                          ),
                          onPressed: () =>
                              context.read<AppSettingsCubit>().toggleLanguage(),
                          child: Text(isArabic ? 'English' : 'العربية'),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    SectionTitle(strings.tr('التفضيلات', 'Preferences')),
                    const SizedBox(height: 10),
                    SectionTileGroup(
                      children: [
                        SectionTileCard(
                          icon: Icons.shield_outlined,
                          title: strings.tr(
                            'الخصوصية والأمان',
                            'Privacy & Security',
                          ),
                          subtitle: strings.tr(
                            'إدارة بياناتك وحماية الحساب',
                            'Manage your data and account protection',
                          ),
                          onTap: () => context.push(AppRoutes.privacySecurity),
                        ),
                        if (hasPassword)
                          SectionTileCard(
                            icon: Icons.lock_outline_rounded,
                            title: strings.tr(
                                'تغيير كلمة المرور', 'Change Password'),
                            subtitle: strings.tr(
                              'تحديث كلمة مرور الحساب',
                              'Update your account password',
                            ),
                            onTap: () => context.push(AppRoutes.resetPassword),
                          ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    _SignOutButton(
                      label: strings.tr('تسجيل الخروج', 'Sign Out'),
                      onPressed: () async {
                        await context.read<AuthCubit>().signOut();
                        if (context.mounted) {
                          context.go(AppRoutes.login);
                        }
                      },
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SignOutButton extends StatelessWidget {
  const _SignOutButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final danger = AppThemeColors.of(context).danger;
    return OutlinedButton.icon(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: danger,
        side: BorderSide(color: danger.withValues(alpha: 0.4)),
      ),
      icon: const Icon(Icons.logout_rounded, size: 20),
      label: Text(label),
    );
  }
}
