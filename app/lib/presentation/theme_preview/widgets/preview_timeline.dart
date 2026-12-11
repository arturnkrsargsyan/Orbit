import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';

/// Sample Today timeline rows.
class PreviewTimeline extends StatelessWidget {
  const PreviewTimeline({super.key});

  @override
  Widget build(BuildContext context) {
    return const Card(
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: OrbitSpacing.sm),
        child: Column(
          children: [
            _Row(
              time: '08:40',
              score: 4,
              title: 'Mood 4',
              detail: 'tired · slow start',
            ),
            _Row(
              time: '13:15',
              score: 8,
              title: 'Lunch with Anna',
              detail: 'in person · went 8/10',
              isInteraction: true,
            ),
            _Row(time: '18:30', score: 3, title: 'Mood 3', detail: 'anxious'),
            _Row(time: '22:05', score: 7, title: 'Mood 7', detail: 'calm'),
          ],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.time,
    required this.score,
    required this.title,
    required this.detail,
    this.isInteraction = false,
  });

  final String time;
  final int score;
  final String title;
  final String detail;
  final bool isInteraction;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: OrbitSpacing.lg,
        vertical: OrbitSpacing.sm,
      ),
      child: Row(
        children: [
          SizedBox(
            width: 44,
            child: Text(
              time,
              style: context.text.labelMedium?.copyWith(
                color: colors.textSecondary,
              ),
            ),
          ),
          Container(
            width: 14,
            height: 14,
            decoration: BoxDecoration(
              color: isInteraction ? colors.surface : colors.mood(score),
              shape: BoxShape.circle,
              border: isInteraction
                  ? Border.all(color: colors.mood(score), width: 3)
                  : null,
            ),
          ),
          const SizedBox(width: OrbitSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: context.text.titleSmall),
                Text(
                  detail,
                  style: context.text.bodySmall?.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
