import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/brand_widgets.dart';
import '../../../../core/widgets/section_tile_card.dart';
import '../../../auth/cubit/auth_cubit.dart';
import '../../../auth/cubit/auth_state.dart';
import '../../../career_preferences/models/career_fields.dart';
import '../../../jobs/presentation/widgets/job_cards.dart';
import '../../../profile_photo/cubit/profile_photo_cubit.dart';
import '../../../profile_photo/presentation/widgets/user_avatar.dart';
import '../../../resume_matching/cubit/resume_matching_cubit.dart';
import '../../cubit/profile_cubit.dart';
import '../../cubit/profile_state.dart';

/// 19 — Profile screen connected to `users/{uid}`, local [UserAvatar], and live stats.
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<ProfileCubit>()..loadProfile(),
      child: const _ProfileView(),
    );
  }
}

class _ProfileView extends StatefulWidget {
  const _ProfileView();

  @override
  State<_ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<_ProfileView> {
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

  /// Field and city in the app language, or the email when no field is saved.
  String _aboutLine(AppStrings strings, ProfileState state) {
    var role = state.targetRole;
    for (final field in careerFields) {
      if (field.name == role) role = localizeCareerField(strings, field);
    }
    return [
      role.isNotEmpty ? role : state.email,
      if (state.city.isNotEmpty) localizeWorkType(strings, state.city),
    ].join(strings.tr('، ', ', '));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strings = AppStrings.of(context);

    return MultiBlocListener(
      listeners: [
        BlocListener<AuthCubit, AuthState>(
          listener: (context, authState) {
            if (authState.status == AuthStatus.loggedOut) {
              context.go(AppRoutes.login);
            }
          },
        ),
        BlocListener<ProfilePhotoCubit, ProfilePhotoState>(
          listenWhen: (prev, curr) =>
              curr.errorType != ProfilePhotoErrorType.none &&
              curr.errorType != prev.errorType,
          listener: (context, photoState) {
            final msg = switch (photoState.errorType) {
              ProfilePhotoErrorType.permissionDenied => strings.tr(
                  'تم رفض إذن الكاميرا أو المعرض. يرجى تفعيله من إعدادات الجهاز.',
                  'Camera or gallery permission denied. Please enable it in device settings.',
                ),
              ProfilePhotoErrorType.generic => strings.tr(
                  'تعذر تحديث الصورة الشخصية. حاول مرة أخرى.',
                  'Could not update profile photo. Please try again.',
                ),
              ProfilePhotoErrorType.none => '',
            };
            if (msg.isNotEmpty) {
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(SnackBar(content: Text(msg)));
            }
          },
        ),
      ],
      child: Scaffold(
        body: BlocBuilder<ProfileCubit, ProfileState>(
          builder: (context, state) {
            final uid = state.uid.isNotEmpty
                ? state.uid
                : (context.read<AuthCubit>().state.user?.uid ?? '');
            final cvAnalysis =
                context.watch<ResumeMatchingCubit>().state.analysis ??
                    state.latestAnalysis;

            return AnnotatedRegion<SystemUiOverlayStyle>(
              value: plainOverlayStyle(context),
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(bottom: 124),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _Cover(
                      child: _ProfilePhoto(uid: uid, name: state.fullName),
                    ),
                    const SizedBox(height: 10),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Column(
                        children: [
                          Text(
                            state.fullName.isNotEmpty &&
                                    state.fullName != 'DEPI User'
                                ? state.fullName
                                : strings.tr('حسابك', 'Your account'),
                            textAlign: TextAlign.center,
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontSize: 23,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _aboutLine(strings, state),
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: AppColors.muted(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
                      child: _CvCard(percentage: cvAnalysis?.matchPercentage),
                    ),
                    ..._rows(context, strings, cvAnalysis?.fileName),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  List<Widget> _rows(
    BuildContext context,
    AppStrings strings,
    String? cvFileName,
  ) {
    final iconColor = AppColors.brandInk(context);

    Future<void> openAndReload(String route, {Object? extra}) async {
      await context.push(route, extra: extra);
      if (context.mounted) context.read<ProfileCubit>().loadProfile();
    }

    final rows = [
      SectionTileCard(
        icon: Icons.tune_rounded,
        iconColor: iconColor,
        title: strings.tr('بتدوّر على إيه؟', 'What you are looking for'),
        subtitle: strings.tr(
          'التخصص والخبرة والمدينة',
          'Field, experience and city',
        ),
        onTap: () => openAndReload(AppRoutes.careerPreferences, extra: true),
      ),
      SectionTileCard(
        icon: Icons.description_outlined,
        iconColor: iconColor,
        title: strings.tr('ملف سيرتك', 'Your CV file'),
        subtitle: cvFileName ??
            strings.tr('لسه ما رفعتش ملف', 'No file uploaded yet'),
        onTap: () => context.push(AppRoutes.cvManagement),
      ),
      SectionTileCard(
        icon: Icons.person_outline_rounded,
        iconColor: iconColor,
        title: strings.tr('الاسم والصورة', 'Name and photo'),
        subtitle: strings.tr(
          'اللي بيظهر في حسابك',
          'What shows on your account',
        ),
        onTap: () => openAndReload(AppRoutes.editProfile),
      ),
      SectionTileCard(
        icon: Icons.settings_outlined,
        iconColor: iconColor,
        title: strings.tr('الإعدادات', 'Settings'),
        subtitle: strings.tr(
          'اللغة والمظهر والخصوصية والخروج',
          'Language, theme, privacy, sign out',
        ),
        onTap: () => context.push(AppRoutes.settings),
      ),
    ];

    return [
      for (final (index, row) in rows.indexed) ...[
        if (index > 0)
          Divider(
            height: 1,
            thickness: 1,
            indent: 22,
            endIndent: 22,
            color: AppThemeColors.of(context).border,
          ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: row,
        ),
      ],
    ];
  }
}

/// Light blue cover with the photo standing over its lower edge.
class _Cover extends StatelessWidget {
  const _Cover({required this.child});

  final Widget child;

  /// How much of the photo hangs below the cover.
  static const double _overhang = 50;

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final background =
        isDark ? AppColors.panel(context) : const Color(0xFFDCE7F6);
    final circle = isDark ? const Color(0xFF27437A) : const Color(0xFFC9DAF1);

    return Stack(
      children: [
        Positioned.fill(
          bottom: _overhang,
          child: ClipRRect(
            borderRadius: const BorderRadius.vertical(
              bottom: Radius.circular(40),
            ),
            child: ColoredBox(
              color: background,
              child: Stack(
                children: [
                  PositionedDirectional(
                    end: -50,
                    top: -40,
                    child: _Circle(size: 210, color: circle),
                  ),
                  PositionedDirectional(
                    start: -34,
                    bottom: -30,
                    child: _Circle(size: 120, color: circle),
                  ),
                ],
              ),
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.only(
            top: MediaQuery.paddingOf(context).top + 48,
          ),
          child: Center(child: child),
        ),
      ],
    );
  }
}

class _Circle extends StatelessWidget {
  const _Circle({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

/// CV strength with a way to its analysis, or to the upload when there is none.
class _CvCard extends StatelessWidget {
  const _CvCard({required this.percentage});

  final int? percentage;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final colors = AppThemeColors.of(context);
    final score = percentage;

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: colors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  strings.tr('قوة سيرتك', 'CV strength'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: colors.textSecondary, fontSize: 13),
                ),
                const SizedBox(height: 2),
                if (score == null)
                  Text(
                    strings.tr('لسه مش معروفة', 'Not known yet'),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  )
                else
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '$score%',
                      textDirection: TextDirection.ltr,
                      style: TextStyle(
                        color: colors.primary,
                        fontSize: 29,
                        fontWeight: FontWeight.w800,
                        height: 1.3,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (score != null) ...[
            MatchBars(
              percentage: score,
              height: 42,
              activeColor: colors.primary,
            ),
            const SizedBox(width: 14),
          ] else
            const SizedBox(width: 10),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.isDark(context)
                  ? AppColors.primaryDark
                  : AppColors.primary,
              foregroundColor: Colors.white,
              minimumSize: const Size(0, 48),
              padding: const EdgeInsets.symmetric(horizontal: 15),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
              textStyle: Theme.of(context).textTheme.labelLarge?.copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
            ),
            onPressed: () => context.push(
              score == null ? AppRoutes.uploadCv : AppRoutes.cvAnalysisResults,
            ),
            child: Text(
              score == null
                  ? strings.tr('ارفع سيرتك', 'Upload CV')
                  : strings.tr('شوف التحليل', 'See analysis'),
            ),
          ),
        ],
      ),
    );
  }
}

/// The user's photo; tapping it opens the photo options.
class _ProfilePhoto extends StatelessWidget {
  const _ProfilePhoto({required this.uid, required this.name});

  final String uid;
  final String name;

  static const double _size = 100;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final colors = AppThemeColors.of(context);

    return BlocBuilder<ProfilePhotoCubit, ProfilePhotoState>(
      builder: (context, photoState) {
        return Semantics(
          button: true,
          label: strings.tr('تغيير الصورة الشخصية', 'Change profile photo'),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: photoState.isSaving || uid.isEmpty
                ? null
                : () => showProfilePhotoOptionsSheet(
                      context,
                      uid: uid,
                      hasPhoto: photoState.hasPhoto,
                    ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                // The ring separates the photo from the cover behind it.
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Theme.of(context).scaffoldBackgroundColor,
                    shape: BoxShape.circle,
                  ),
                  child: UserAvatar(
                    photoPath: photoState.photoPath,
                    displayName: name,
                    size: _size,
                    cacheVersion: photoState.version,
                    initialBackground: AppColors.isDark(context)
                        ? AppColors.primaryDark
                        : AppColors.primary,
                    initialColor: Colors.white,
                  ),
                ),
                if (photoState.isSaving)
                  const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2.5),
                  ),
                PositionedDirectional(
                  bottom: 0,
                  end: 0,
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: colors.surface,
                      shape: BoxShape.circle,
                      border: Border.all(color: colors.border),
                    ),
                    child: Icon(
                      Icons.photo_camera_outlined,
                      size: 19,
                      color: colors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
