import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../localization/app_strings.dart';
import '../theme/app_colors.dart';
import 'brand_widgets.dart';

/// Main 5-tab shell with the JobMatch bottom navigation bar.
class MainShellScaffold extends StatelessWidget {
  const MainShellScaffold({
    super.key,
    required this.navigationShell,
  });

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final selectedIndex = navigationShell.currentIndex;

    final items = [
      (
        icon: Icons.home_outlined,
        activeIcon: Icons.home_rounded,
        label: strings.tabHome,
      ),
      (
        icon: Icons.work_outline_rounded,
        activeIcon: Icons.work_rounded,
        label: strings.tabJobs,
      ),
      (
        icon: Icons.bookmark_border_rounded,
        activeIcon: Icons.bookmark_rounded,
        label: strings.tabSaved,
      ),
      (
        icon: Icons.assignment_outlined,
        activeIcon: Icons.assignment_rounded,
        label: strings.tabApplications,
      ),
      (
        icon: Icons.person_outline_rounded,
        activeIcon: Icons.person_rounded,
        label: strings.tabProfile,
      ),
    ];

    return PopScope(
      canPop: selectedIndex == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && selectedIndex != 0) {
          navigationShell.goBranch(0);
        }
      },
      child: Scaffold(
        extendBody: true,
        body: navigationShell,
        bottomNavigationBar: AnnotatedRegion<SystemUiOverlayStyle>(
          value: brandOverlayStyle(
            context,
            navigationBarColor: Theme.of(context).scaffoldBackgroundColor,
          ),
          child: _BrandNavBar(
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  child: _NavItem(
                    icon: i == selectedIndex
                        ? items[i].activeIcon
                        : items[i].icon,
                    label: items[i].label,
                    isSelected: i == selectedIndex,
                    onTap: () => navigationShell.goBranch(
                      i,
                      initialLocation: i == selectedIndex,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Floating navy bar. The page fades out behind it while scrolling.
class _BrandNavBar extends StatelessWidget {
  const _BrandNavBar({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final background = Theme.of(context).scaffoldBackgroundColor;
    return Stack(
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [background.withValues(alpha: 0), background],
                  stops: const [0, 0.55],
                ),
              ),
            ),
          ),
        ),
        SafeArea(
          top: false,
          minimum: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 20, 14, 0),
            child: Material(
              color: AppColors.panel(context),
              borderRadius: BorderRadius.circular(26),
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Row(children: children),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: isSelected,
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 46,
                height: 30,
                decoration: BoxDecoration(
                  color: AppColors.accent.withValues(
                    alpha: isSelected ? 1 : 0,
                  ),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Icon(
                  icon,
                  size: 22,
                  color:
                      isSelected ? AppColors.primary : AppColors.onBrandMuted,
                ),
              ),
              const SizedBox(height: 3),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: TextStyle(
                    color: isSelected ? Colors.white : AppColors.onBrandMuted,
                    fontSize: 12,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w400,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
