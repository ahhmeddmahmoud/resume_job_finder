import 'package:material_ui/material_ui.dart';

/// Semantic color tokens exposed via [ThemeExtension] for Light and Pure-Black Dark modes.
class AppThemeColors extends ThemeExtension<AppThemeColors> {
  const AppThemeColors({
    required this.primary,
    required this.onPrimary,
    required this.success,
    required this.warning,
    required this.danger,
    required this.surface,
    required this.surfaceElevated,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.chipBackground,
    required this.chipForeground,
  });

  final Color primary;
  final Color onPrimary;
  final Color success;
  final Color warning;
  final Color danger;
  final Color surface;
  final Color surfaceElevated;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;
  final Color chipBackground;
  final Color chipForeground;

  static const AppThemeColors light = AppThemeColors(
    primary: Color(0xFF5A22E8),
    onPrimary: Color(0xFFFFFFFF),
    success: Color(0xFF0B7A55),
    warning: Color(0xFF8A5A00),
    danger: Color(0xFFD92D4A),
    surface: Color(0xFFFFFFFF),
    surfaceElevated: Color(0xFFEFE9FF),
    border: Color(0xFFE3DAFF),
    textPrimary: Color(0xFF1E0B52),
    textSecondary: Color(0xFF655A85),
    chipBackground: Color(0xFFEFE9FF),
    chipForeground: Color(0xFF4517BD),
  );

  static const AppThemeColors dark = AppThemeColors(
    primary: Color(0xFFC9B6FF),
    onPrimary: Color(0xFF1E0B52),
    success: Color(0xFF5EE0B0),
    warning: Color(0xFFFFC83D),
    danger: Color(0xFFFF8A9B),
    surface: Color(0xFF23124F),
    surfaceElevated: Color(0xFF35207A),
    border: Color(0xFF3B2680),
    textPrimary: Color(0xFFFFFFFF),
    textSecondary: Color(0xFFBDB0E0),
    chipBackground: Color(0xFF35207A),
    chipForeground: Color(0xFFE3DAFF),
  );

  static AppThemeColors of(BuildContext context) {
    return Theme.of(context).extension<AppThemeColors>() ??
        (Theme.of(context).brightness == Brightness.dark ? dark : light);
  }

  @override
  AppThemeColors copyWith({
    Color? primary,
    Color? onPrimary,
    Color? success,
    Color? warning,
    Color? danger,
    Color? surface,
    Color? surfaceElevated,
    Color? border,
    Color? textPrimary,
    Color? textSecondary,
    Color? chipBackground,
    Color? chipForeground,
  }) {
    return AppThemeColors(
      primary: primary ?? this.primary,
      onPrimary: onPrimary ?? this.onPrimary,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      danger: danger ?? this.danger,
      surface: surface ?? this.surface,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      border: border ?? this.border,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      chipBackground: chipBackground ?? this.chipBackground,
      chipForeground: chipForeground ?? this.chipForeground,
    );
  }

  @override
  AppThemeColors lerp(ThemeExtension<AppThemeColors>? other, double t) {
    if (other is! AppThemeColors) return this;
    return AppThemeColors(
      primary: Color.lerp(primary, other.primary, t)!,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t)!,
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t)!,
      border: Color.lerp(border, other.border, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      chipBackground: Color.lerp(chipBackground, other.chipBackground, t)!,
      chipForeground: Color.lerp(chipForeground, other.chipForeground, t)!,
    );
  }
}

/// JobMatch brand palette: strong violet, warm gold and soft lilac.
class AppColors {
  AppColors._();

  // Brand
  static const Color primary = Color(0xFF5A22E8);
  static const Color primaryDark = Color(0xFF7B4DFF);
  static const Color primaryDeep = Color(0xFF4517BD);
  static const Color secondary = Color(0xFF7B4DFF);
  static const Color accent = Color(0xFFFFC83D);
  static const Color ink = Color(0xFF1E0B52);
  static const Color lilac = Color(0xFFEFE9FF);
  static const Color onBrandMuted = Color(0xFFE4DAFF);

  // Status
  static const Color success = Color(0xFF10B981);
  static const Color warning = Color(0xFFFFC83D);
  static const Color error = Color(0xFFD92D4A);

  // Light Soft Tints
  static const Color softGreenBg = Color(0xFFE6F8F1);
  static const Color softAmberBg = Color(0xFFFFF0C7);

  // Light Surfaces
  static const Color lightBackground = Color(0xFFF8F6FF);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceVariant = Color(0xFFEFE9FF);
  static const Color lightTextPrimary = ink;
  static const Color lightTextSecondary = Color(0xFF655A85);
  static const Color lightBorder = Color(0xFFE3DAFF);

  // Dark Surfaces
  static const Color darkBackground = Color(0xFF120733);
  static const Color darkSurface = Color(0xFF23124F);
  static const Color darkSurfaceVariant = Color(0xFF35207A);
  static const Color darkTextPrimary = Color(0xFFFFFFFF);
  static const Color darkTextSecondary = Color(0xFFBDB0E0);
  static const Color darkBorder = Color(0xFF3B2680);

  /// Violet that stays readable as text or icon in both themes.
  static Color brandInk(BuildContext context) =>
      AppThemeColors.of(context).primary;

  /// Secondary text color for the current theme.
  static Color muted(BuildContext context) =>
      AppThemeColors.of(context).textSecondary;

  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color softBlue(BuildContext context) =>
      AppThemeColors.of(context).chipBackground;

  static Color softBlueFg(BuildContext context) =>
      AppThemeColors.of(context).chipForeground;

  static Color softGreen(BuildContext context) =>
      isDark(context) ? success.withValues(alpha: 0.16) : softGreenBg;

  static Color softAmber(BuildContext context) =>
      isDark(context) ? warning.withValues(alpha: 0.16) : softAmberBg;

  static Color softNeutral(BuildContext context) =>
      AppThemeColors.of(context).surfaceElevated;
}
