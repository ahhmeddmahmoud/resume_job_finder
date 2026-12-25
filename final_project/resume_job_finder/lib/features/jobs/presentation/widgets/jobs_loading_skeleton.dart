import 'package:material_ui/material_ui.dart';
import 'package:shimmer/shimmer.dart';

import '../../../../core/theme/app_colors.dart';

class JobsLoadingSkeleton extends StatelessWidget {
  const JobsLoadingSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final base = isDark ? AppColors.darkSurfaceVariant : AppColors.lightBorder;
    final highlight = isDark ? AppColors.darkBorder : AppColors.lightBackground;

    Widget box({double? width, double height = 14, double radius = 8}) {
      return Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(radius),
        ),
      );
    }

    return Shimmer.fromColors(
      baseColor: base,
      highlightColor: highlight,
      child: ListView.separated(
        padding: const EdgeInsets.all(20),
        itemCount: 7,
        separatorBuilder: (context, index) => const SizedBox(height: 28),
        itemBuilder: (context, index) => Row(
          children: [
            box(width: 50, height: 50, radius: 14),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  box(height: 15),
                  const SizedBox(height: 8),
                  box(width: 130, height: 12),
                ],
              ),
            ),
            const SizedBox(width: 24),
            box(width: 38, height: 38),
          ],
        ),
      ),
    );
  }
}
