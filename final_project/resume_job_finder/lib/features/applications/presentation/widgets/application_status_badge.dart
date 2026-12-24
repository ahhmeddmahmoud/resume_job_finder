import 'package:material_ui/material_ui.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../models/job_application_model.dart';

/// Colored label with the current application status.
class ApplicationStatusBadge extends StatelessWidget {
  const ApplicationStatusBadge({super.key, required this.status});

  final ApplicationStatus status;

  @override
  Widget build(BuildContext context) {
    final colors = AppThemeColors.of(context);
    final (Color background, Color foreground) = switch (status) {
      ApplicationStatus.accepted => (AppColors.accent, AppColors.ink),
      ApplicationStatus.rejected => (
          colors.danger.withValues(alpha: 0.14),
          colors.danger,
        ),
      _ => (colors.chipBackground, colors.chipForeground),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        status.localizedLabel(isArabic: AppStrings.of(context).isArabic),
        style: TextStyle(
          color: foreground,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
