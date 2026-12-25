import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Full-width brand button: navy by default, coral when [isAccent] is set.
class GradientPrimaryButton extends StatelessWidget {
  const GradientPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.isAccent = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final bool isAccent;

  @override
  Widget build(BuildContext context) {
    final isDisabled = isLoading || onPressed == null;
    final background = isAccent
        ? AppColors.accent
        : (AppColors.isDark(context)
            ? AppColors.primaryDark
            : AppColors.primary);
    final foreground = isAccent ? AppColors.ink : Colors.white;

    return SizedBox(
      height: 56,
      width: double.infinity,
      child: Material(
        color: isDisabled ? background.withValues(alpha: 0.45) : background,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: isDisabled ? null : onPressed,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Center(
              child: isLoading
                  ? SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        valueColor: AlwaysStoppedAnimation<Color>(foreground),
                      ),
                    )
                  : Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: foreground,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
