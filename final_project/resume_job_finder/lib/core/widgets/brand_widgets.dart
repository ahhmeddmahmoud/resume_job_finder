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

  /// Height and end offset of a person, relative to the space it stands in.
  /// The photos have different shapes, so each one needs its own values.
  static ({double height, double end}) placement(String image) {
    return switch (image) {
      personFocused => (height: 0.95, end: -0.05),
      personHappy => (height: 1.0, end: -0.03),
      personMobile || personExcited => (height: 1.13, end: -0.02),
      _ => (height: 1.18, end: -0.12),
    };
  }
}

/// System bars for screens that are navy from top to bottom.
const SystemUiOverlayStyle brandFullScreenOverlayStyle = SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  statusBarIconBrightness: Brightness.light,
  statusBarBrightness: Brightness.dark,
  systemNavigationBarColor: AppColors.primary,
  systemNavigationBarIconBrightness: Brightness.light,
);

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
/// The sheet is white, so on a light page the mark sits on a navy tile.
/// Optionally followed by the app name, white unless [color] is given.
class BrandLogo extends StatelessWidget {
  const BrandLogo({
    super.key,
    this.size = 44,
    this.showName = true,
    this.color = Colors.white,
    this.onTile = false,
  });

  final double size;
  final bool showName;
  final Color color;
  final bool onTile;

  @override
  Widget build(BuildContext context) {
    final markSize = onTile ? size * 0.74 : size;
    final mark = Image.asset(
      BrandImages.logoMark,
      width: markSize,
      height: markSize,
      filterQuality: FilterQuality.medium,
      excludeFromSemantics: true,
    );

    return Directionality(
      textDirection: TextDirection.ltr,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (onTile)
            Container(
              width: size,
              height: size,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(size * 0.28),
              ),
              child: mark,
            )
          else
            mark,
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

/// Row above a header: back button when there is a page to go back to, title
/// and an optional action.
class BrandTopBar extends StatelessWidget {
  const BrandTopBar({super.key, this.title, this.trailing});

  final String? title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          children: [
            if (context.canPop()) ...[
              BrandIconButton(
                icon: Icons.arrow_back_ios_new_rounded,
                tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                onPressed: () => context.pop(),
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Text(
                title ?? '',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (trailing != null) trailing!,
          ],
        ),
      ),
    );
  }
}

/// Navy card with rounded corners and a lighter circle in its lower corner.
class BrandPanel extends StatelessWidget {
  const BrandPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.circleSize = 220,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double circleSize;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(30),
      child: ColoredBox(
        color: AppColors.panel(context),
        child: Stack(
          children: [
            PositionedDirectional(
              end: -30,
              bottom: -64,
              child: Container(
                width: circleSize,
                height: circleSize,
                decoration: BoxDecoration(
                  color: AppColors.isDark(context)
                      ? const Color(0xFF27437A)
                      : AppColors.primaryDeep,
                  shape: BoxShape.circle,
                ),
              ),
            ),
            SizedBox(
              width: double.infinity,
              child: Padding(padding: padding, child: child),
            ),
          ],
        ),
      ),
    );
  }
}

/// [BrandPanel] with a person rising above its top edge.
///
/// The text in [child] can make the panel taller, so larger system fonts never
/// get cut.
class PersonPanel extends StatelessWidget {
  const PersonPanel({super.key, required this.image, required this.child});

  final String image;
  final Widget child;

  static const double _rise = 48;

  @override
  Widget build(BuildContext context) {
    final placement = BrandImages.placement(image);

    return LayoutBuilder(
      builder: (context, constraints) {
        final personWidth = (constraints.maxWidth * 0.55).clamp(150.0, 210.0);
        final personHeight = personWidth * placement.height;

        return Stack(
          children: [
            Positioned.fill(
              top: _rise,
              child: BrandPanel(
                padding: EdgeInsets.zero,
                circleSize: personWidth + 20,
                child: const SizedBox.shrink(),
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
                        end: personWidth * placement.end,
                        bottom: 0,
                        child: Image.asset(image, height: personHeight),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsetsDirectional.fromSTEB(
                20,
                _rise + 18,
                personWidth - 6,
                18,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: personHeight - 76),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [child],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Top of a secondary page: back button and a panel with title and subtitle.
class BrandPageHeader extends StatelessWidget {
  const BrandPageHeader({
    super.key,
    required this.title,
    required this.image,
    this.subtitle,
    this.trailing,
  });

  final String title;
  final String image;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (context.canPop() || trailing != null)
          BrandTopBar(trailing: trailing),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: PersonPanel(
            image: image,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    height: 1.5,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    subtitle!,
                    style: const TextStyle(
                      color: AppColors.onBrandMuted,
                      fontSize: 13,
                      height: 1.65,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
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
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        child: child,
      ),
    );
  }
}

/// Scrollable page on the plain background.
class BrandScrollPage extends StatelessWidget {
  const BrandScrollPage({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: plainOverlayStyle(context),
      child: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        ),
      ),
    );
  }
}

/// Rounded square icon button with a thin border.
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
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colors.border),
      ),
      child: SizedBox(
        width: 48,
        height: 48,
        child: IconButton(
          tooltip: tooltip,
          onPressed: onPressed,
          icon: Icon(icon, size: 22, color: colors.textPrimary),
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

/// Reads text by its own language, not by the language of the screen.
TextDirection textDirectionOf(String text) =>
    RegExp(r'[\u0600-\u06FF]').hasMatch(text)
        ? TextDirection.rtl
        : TextDirection.ltr;

/// A point with a check when it is met, or a plus when it still needs work.
class CheckRow extends StatelessWidget {
  const CheckRow({super.key, required this.label, required this.isMet});

  final String label;
  final bool isMet;

  @override
  Widget build(BuildContext context) {
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    return Container(
      constraints: const BoxConstraints(minHeight: 46),
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: AppThemeColors.of(context).border),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: isMet ? AppColors.panel(context) : AppColors.accent,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              isMet ? Icons.check_rounded : Icons.add_rounded,
              size: 17,
              color: isMet ? Colors.white : AppColors.primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              // Keeps "C++" from turning into "++C" on Arabic screens.
              textDirection: textDirectionOf(label),
              textAlign: isRtl ? TextAlign.right : TextAlign.left,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                height: 1.5,
              ),
            ),
          ),
        ],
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
