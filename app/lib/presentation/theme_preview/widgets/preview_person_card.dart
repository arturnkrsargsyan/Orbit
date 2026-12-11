import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';

/// A sample People row as a card.
class PreviewPersonCard extends StatelessWidget {
  const PreviewPersonCard({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(OrbitSpacing.lg),
        child: Row(
          children: [
            CircleAvatar(
              radius: 22,
              backgroundColor: colors.accentSoft,
              child: Text(
                'AK',
                style: context.text.titleSmall?.copyWith(color: colors.accent),
              ),
            ),
            const SizedBox(width: OrbitSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Anna', style: context.text.titleMedium),
                  Text(
                    'Last spoke 3 days ago · closeness 8',
                    style: context.text.bodySmall?.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            for (final score in const [6, 7, 9, 8])
              Container(
                width: 6,
                height: 6.0 + score * 2,
                margin: const EdgeInsets.only(left: 3),
                decoration: BoxDecoration(
                  color: colors.mood(score),
                  borderRadius: OrbitRadii.pillAll,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
