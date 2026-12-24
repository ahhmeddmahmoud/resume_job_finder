import 'package:material_ui/material_ui.dart';

import '../../../../core/widgets/brand_widgets.dart';

class ExperienceYearsStepper extends StatelessWidget {
  const ExperienceYearsStepper({
    super.key,
    required this.years,
    required this.label,
    required this.onIncrement,
    required this.onDecrement,
    this.enabled = true,
  });

  final int years;
  final String label;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton.filledTonal(
              onPressed: enabled && years > 0 ? onDecrement : null,
              icon: const Icon(Icons.remove_rounded),
            ),
            Column(
              children: [
                MatchBars(percentage: (years * 10).clamp(0, 100), height: 24),
                const SizedBox(height: 6),
                Text(
                  label,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            IconButton.filledTonal(
              onPressed: enabled && years < 25 ? onIncrement : null,
              icon: const Icon(Icons.add_rounded),
            ),
          ],
        ),
      ),
    );
  }
}
