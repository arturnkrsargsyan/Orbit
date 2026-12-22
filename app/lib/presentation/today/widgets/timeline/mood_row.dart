import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/today/widgets/timeline/other_zone_mark.dart';
import 'package:orbit/presentation/today/widgets/timeline/timeline_row.dart';
import 'package:orbit_core/orbit_core.dart';

/// A mood on Today's timeline: score, tags and note by its dot.
class MoodRow extends StatelessWidget {
  const MoodRow({
    required this.mood,
    required this.isFirst,
    required this.isLast,
    required this.isInOtherZone,
    required this.isHighlighted,
    required this.onTap,
    super.key,
  });

  final MoodEntry mood;
  final bool isFirst;
  final bool isLast;
  final bool isInOtherZone;
  final bool isHighlighted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final score = mood.score.value;
    final time = context.formatTime(mood.moment.wallTime);
    final tags = mood.tags.map((t) => t.label).join(' · ');
    final note = mood.note;

    return TimelineRow(
      time: time,
      dot: TimelineDot.filled,
      dotColor: colors.mood(score),
      isFirst: isFirst,
      isLast: isLast,
      isHighlighted: isHighlighted,
      onTap: onTap,
      semanticsLabel:
          'Mood $score at $time'
          '${tags.isEmpty ? '' : ', $tags'}'
          '${note == null ? '' : ', $note'}',
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('Mood $score', style: context.text.titleMedium),
              if (isInOtherZone) OtherZoneMark(moment: mood.moment),
            ],
          ),
          if (tags.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: OrbitSpacing.xxs),
              child: Text(
                tags,
                style: context.text.bodySmall?.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ),
          if (note != null)
            Padding(
              padding: const EdgeInsets.only(top: OrbitSpacing.xxs),
              child: Text(
                note,
                maxLines: TimelineRow.noteLines,
                overflow: TextOverflow.ellipsis,
                style: context.text.bodyLarge,
              ),
            ),
        ],
      ),
    );
  }
}
