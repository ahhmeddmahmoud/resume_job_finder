import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Bundled brand photos.
class BrandImages {
  BrandImages._();

  static const String logoMark = 'assets/images/logo_mark.png';
  static const String googleLogo = 'assets/images/google_logo.png';

  static const String personReady = 'assets/images/person_ready.webp';
  static const String personHappy = 'assets/images/person_happy.webp';
  static const String personFocused = 'assets/images/person_focused.webp';
  static const String personExcited = 'assets/images/person_excited.webp';
  static const String personMobile = 'assets/images/person_mobile.webp';

  static const String jobTeam = 'assets/images/job_team.jpg';
  static const String jobFocus = 'assets/images/job_focus.jpg';
  static const String jobLaptop = 'assets/images/job_laptop.jpg';
}

/// System bars for screens that are navy from top to bottom.
const SystemUiOverlayStyle brandFullScreenOverlayStyle = SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  statusBarIconBrightness: Brightness.light,
  statusBarBrightness: Brightness.dark,
  systemNavigationBarColor: AppColors.primary,
  systemNavigationBarIconBrightness: Brightness.light,
);

/// System bars for screens with a navy or photo header above a normal page.
///
/// [navigationBarColor] defaults to the page background.
SystemUiOverlayStyle brandOverlayStyle(
  BuildContext context, {
  Color? navigationBarColor,
}) {
  return SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
    systemNavigationBarColor:
        navigationBarColor ?? Theme.of(context).scaffoldBackgroundColor,
    systemNavigationBarIconBrightness:
        AppColors.isDark(context) ? Brightness.light : Brightness.dark,
  );
}

/// System bars for screens that start with the plain page background.
SystemUiOverlayStyle plainOverlayStyle(BuildContext context) {
  final isDark = AppColors.isDark(context);
  return SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
    statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
    systemNavigationBarColor: Theme.of(context).scaffoldBackgroundColor,
    systemNavigationBarIconBrightness:
        isDark ? Brightness.light : Brightness.dark,
  );
}

/// Five rising bars that show a match percentage: 80% lights four of five.
class MatchBars extends StatelessWidget {
  const MatchBars({
    super.key,
    required this.percentage,
    this.height = 26,
    this.activeColor,
    this.inactiveColor,
  });

  final int percentage;
  final double height;
  final Color? activeColor;
  final Color? inactiveColor;

  static int filledBars(int percentage) {
    if (percentage <= 0) return 0;
    return (percentage / 20).round().clamp(1, 5);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final active =
        activeColor ?? (isDark ? AppColors.accent : const Color(0xFF1F4A8C));
    final inactive = inactiveColor ??
        (isDark ? const Color(0xFF2C4064) : const Color(0xFFD3DEF0));
    final filled = filledBars(percentage);
    final barWidth = height * 0.23;

    return ExcludeSemantics(
      child: SizedBox(
        height: height,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (var i = 0; i < 5; i++) ...[
              if (i > 0) SizedBox(width: barWidth * 0.5),
              Container(
                width: barWidth,
                height: height * (0.32 + 0.17 * i),
                decoration: BoxDecoration(
                  color: i < filled ? active : inactive,
                  borderRadius: BorderRadius.circular(barWidth * 0.42),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// JobMatch logo: a CV and the right person found through a lens.
///
/// Made for navy backgrounds, optionally followed by the app name.
class BrandLogo extends StatelessWidget {
  const BrandLogo({
    super.key,
    this.size = 44,
    this.showName = true,
    this.color = Colors.white,
  });

  final double size;
  final bool showName;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(
            BrandImages.logoMark,
            width: size,
            height: size,
            filterQuality: FilterQuality.medium,
            excludeFromSemantics: true,
          ),
          if (showName) ...[
            SizedBox(width: size * 0.2),
            Text(
              'JobMatch',
              style: TextStyle(
                color: color,
                fontSize: size * 0.46,
                fontWeight: FontWeight.w800,
                height: 1.2,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Navy header with a cut-out person standing on the trailing side.
///
/// The text in [child] decides the height, so long names and larger system
/// fonts never get cut. [withSheetCap] draws the rounded top of the sheet
/// that follows; otherwise the header has rounded bottom corners.
class BrandHeader extends StatelessWidget {
  const BrandHeader({
    super.key,
    required this.child,
    this.image,
    this.imageHeight = 220,
    this.imageEnd = -30,
    this.minHeight = 0,
    this.withSheetCap = false,
    this.padding = const EdgeInsetsDirectional.fromSTEB(20, 14, 20, 24),
  });

  final Widget child;
  final String? image;
  final double imageHeight;
  final double imageEnd;
  final double minHeight;
  final bool withSheetCap;
  final EdgeInsetsDirectional padding;

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;

    return Container(
      width: double.infinity,
      constraints: BoxConstraints(minHeight: minHeight + topInset),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: withSheetCap
            ? null
            : const BorderRadius.vertical(bottom: Radius.circular(34)),
      ),
      child: Stack(
        children: [
          if (image != null) ...[
            PositionedDirectional(
              end: 0,
              bottom: 0,
              child: Container(
                width: imageHeight * 0.58,
                height: imageHeight * 0.8,
                decoration: const BoxDecoration(
                  color: AppColors.accent,
                  borderRadius: BorderRadiusDirectional.only(
                    topStart: Radius.circular(36),
                  ),
                ),
              ),
            ),
            PositionedDirectional(
              end: imageEnd,
              bottom: 0,
              child: ExcludeSemantics(
                child: Image.asset(image!, height: imageHeight),
              ),
            ),
          ],
          Padding(
            padding: padding.add(
              EdgeInsets.only(top: topInset, bottom: withSheetCap ? 28 : 0),
            ),
            child: child,
          ),
          if (withSheetCap)
            const Positioned(left: 0, right: 0, bottom: -1, child: SheetCap()),
        ],
      ),
    );
  }
}

/// [BrandHeader] with a back button, title and subtitle for secondary pages.
class BrandPageHeader extends StatelessWidget {
  const BrandPageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.image,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final String? image;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final canPop = context.canPop();

    return BrandHeader(
      image: image,
      imageHeight: 190,
      imageEnd: -34,
      minHeight: image != null ? 232 : 0,
      withSheetCap: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (canPop || trailing != null) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                if (canPop)
                  BrandIconButton(
                    icon: Icons.arrow_back_ios_new_rounded,
                    tooltip:
                        MaterialLocalizations.of(context).backButtonTooltip,
                    onPressed: () => context.pop(),
                  )
                else
                  const SizedBox(width: 48),
                if (trailing != null) trailing!,
              ],
            ),
            const SizedBox(height: 16),
          ],
          Padding(
            padding: EdgeInsetsDirectional.only(end: image != null ? 140 : 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: textTheme.titleLarge?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    height: 1.45,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    subtitle!,
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppColors.onBrandMuted,
                      height: 1.65,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Side and bottom spacing for the content below a page header.
class BrandPageBody extends StatelessWidget {
  const BrandPageBody({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 4, 24, 28),
        child: child,
      ),
    );
  }
}

/// Rounded top edge of the content sheet below a navy or photo header.
class SheetCap extends StatelessWidget {
  const SheetCap({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 30,
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(34)),
      ),
    );
  }
}

/// Scrollable page that starts with a [BrandHeader]. A navy strip stays
/// behind the status bar so its icons remain readable while scrolling.
class BrandScrollPage extends StatelessWidget {
  const BrandScrollPage({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: brandOverlayStyle(context),
      child: Stack(
        children: [
          Positioned.fill(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children,
              ),
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: MediaQuery.paddingOf(context).top,
            child: const ColoredBox(color: AppColors.primary),
          ),
        ],
      ),
    );
  }
}

/// Rounded square icon button used on top of navy and photo headers.
class BrandIconButton extends StatelessWidget {
  const BrandIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.tooltip,
  });

  final IconData icon;
  final VoidCallback onPressed;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final colors = AppThemeColors.of(context);
    return Material(
      color: colors.surface,
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        width: 48,
        height: 48,
        child: IconButton(
          tooltip: tooltip,
          onPressed: onPressed,
          icon: Icon(icon, size: 22, color: colors.primary),
        ),
      ),
    );
  }
}

/// Bold section heading.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w800,
          ),
    );
  }
}

/// Empty state with a brand photo inside a coral circle.
class BrandEmptyState extends StatelessWidget {
  const BrandEmptyState({
    super.key,
    required this.image,
    required this.title,
    this.message,
    this.action,
  });

  final String image;
  final String title;
  final String? message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(28, 24, 28, 112),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            PersonInCircle(image: image, size: 190),
            const SizedBox(height: 22),
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            if (message != null) ...[
              const SizedBox(height: 8),
              Text(
                message!,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: AppColors.muted(context),
                  height: 1.6,
                ),
              ),
            ],
            if (action != null) ...[
              const SizedBox(height: 22),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}

/// Person whose head rises above a coral circle.
class PersonInCircle extends StatelessWidget {
  const PersonInCircle({super.key, required this.image, this.size = 180});

  final String image;
  final double size;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox(
        width: size,
        height: size * 1.16,
        child: Stack(
          children: [
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: size,
              child: const DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.accent,
                  shape: BoxShape.circle,
                ),
              ),
            ),
            Positioned.fill(
              child: ClipRRect(
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(size / 2),
                ),
                child: Image.asset(
                  image,
                  fit: BoxFit.cover,
                  alignment: Alignment.topCenter,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
