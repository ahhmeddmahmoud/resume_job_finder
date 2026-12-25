import 'package:material_ui/material_ui.dart';

/// Semantic color tokens exposed via [ThemeExtension] for light and dark modes.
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
    primary: Color(0xFF1F4A8C),
    onPrimary: Color(0xFFFFFFFF),
    success: Color(0xFF0B7A55),
    warning: Color(0xFF7A2E12),
    danger: Color(0xFFC81E3E),
    surface: Color(0xFFFFFFFF),
    surfaceElevated: Color(0xFFEEF2F8),
    border: Color(0xFFDFE5EE),
    textPrimary: Color(0xFF101D36),
    textSecondary: Color(0xFF566075),
    chipBackground: Color(0xFFE6EDF8),
    chipForeground: Color(0xFF173A70),
  );

  static const AppThemeColors dark = AppThemeColors(
    primary: Color(0xFFFFB199),
    onPrimary: Color(0xFF14294D),
    success: Color(0xFF5EE0B0),
    warning: Color(0xFFFFB199),
    danger: Color(0xFFFF8A9B),
    surface: Color(0xFF14223D),
    surfaceElevated: Color(0xFF20355A),
    border: Color(0xFF26385A),
    textPrimary: Color(0xFFF2F5FA),
    textSecondary: Color(0xFFA9B5C9),
    chipBackground: Color(0xFF20355A),
    chipForeground: Color(0xFFD3DEF0),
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

/// JobMatch brand palette: navy, warm coral and white.
class AppColors {
  AppColors._();

  // Brand
  static const Color primary = Color(0xFF14294D);
  static const Color primaryDark = Color(0xFF3A5484);
  static const Color primaryDeep = Color(0xFF213E70);
  static const Color secondary = Color(0xFF3A5484);
  static const Color accent = Color(0xFFFF8F6B);
  static const Color ink = Color(0xFF101D36);
  static const Color lilac = Color(0xFFE6EDF8);
  static const Color onBrandMuted = Color(0xFFCDD8E8);

  // Status
  static const Color success = Color(0xFF10B981);
  static const Color warning = Color(0xFFFF8F6B);
  static const Color error = Color(0xFFC81E3E);

  // Light Soft Tints
  static const Color softGreenBg = Color(0xFFE6F8F1);
  static const Color softAmberBg = Color(0xFFFFE5DB);

  // Light Surfaces
  static const Color lightBackground = Color(0xFFFFFFFF);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightTextPrimary = ink;
  static const Color lightTextSecondary = Color(0xFF566075);
  static const Color lightBorder = Color(0xFFDFE5EE);

  // Dark Surfaces
  static const Color darkBackground = Color(0xFF0B1426);
  static const Color darkSurface = Color(0xFF14223D);
  static const Color darkSurfaceVariant = Color(0xFF20355A);
  static const Color darkTextPrimary = Color(0xFFF2F5FA);
  static const Color darkTextSecondary = Color(0xFFA9B5C9);
  static const Color darkBorder = Color(0xFF26385A);

  /// Brand color that stays readable as text or icon in both themes.
  static Color brandInk(BuildContext context) =>
      AppThemeColors.of(context).primary;

  /// Secondary text color for the current theme.
  static Color muted(BuildContext context) =>
      AppThemeColors.of(context).textSecondary;

  /// Navy panel, one step lighter on dark pages so that it stays visible.
  static Color panel(BuildContext context) =>
      isDark(context) ? const Color(0xFF1C3055) : primary;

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
