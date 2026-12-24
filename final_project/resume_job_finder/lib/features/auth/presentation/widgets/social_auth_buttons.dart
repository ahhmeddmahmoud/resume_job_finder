import 'package:material_ui/material_ui.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/brand_widgets.dart';

/// Google sign-in button below an "or" divider.
class SocialAuthButtons extends StatelessWidget {
  const SocialAuthButtons({
    super.key,
    required this.onGooglePressed,
    this.enabled = true,
  });

  final VoidCallback onGooglePressed;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final dividerColor = Theme.of(context).dividerColor.withValues(alpha: 0.4);

    return Column(
      children: [
        Row(
          children: [
            Expanded(child: Divider(color: dividerColor)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(
                strings.orContinueWith,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
            Expanded(child: Divider(color: dividerColor)),
          ],
        ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: enabled ? onGooglePressed : null,
          style: OutlinedButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: AppColors.ink,
          ),
          icon: Opacity(
            opacity: enabled ? 1 : 0.5,
            child: Image.asset(
              BrandImages.googleLogo,
              width: 22,
              height: 22,
              filterQuality: FilterQuality.medium,
              excludeFromSemantics: true,
            ),
          ),
          label: Text(strings.continueWithGoogle),
        ),
      ],
    );
  }
}
