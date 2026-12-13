import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';

/// "From plan: Dinner at Ani's": the plan an interaction was logged for.
class PlanOrigin extends StatelessWidget {
  const PlanOrigin({required this.title, super.key});

  final String title;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: OrbitSpacing.md,
        vertical: OrbitSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: colors.accentSoft,
        borderRadius: OrbitRadii.mdAll,
      ),
      child: Row(
        children: [
          Icon(Icons.event_available_outlined, size: 18, color: colors.accent),
          const SizedBox(width: OrbitSpacing.sm),
          Expanded(
            child: Text(
              'From plan: $title',
              style: context.text.bodyMedium,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
