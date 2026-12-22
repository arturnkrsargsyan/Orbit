import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/today/day_watcher/day_watcher_cubit.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/core/ui/widgets/person_avatar_stack.dart';
import 'package:orbit/presentation/interactions/utils/interaction_labels.dart';
import 'package:orbit/presentation/today/widgets/timeline/other_zone_mark.dart';
import 'package:orbit/presentation/today/widgets/timeline/timeline_row.dart';

/// An interaction on Today's timeline: who and how, how it went, the mood
/// after (inside the row, not as a second one), and the note that matters.
class InteractionRow extends StatelessWidget {
  const InteractionRow({
    required this.entry,
    required this.isFirst,
    required this.isLast,
    required this.isInOtherZone,
    required this.isHighlighted,
    required this.onTap,
    super.key,
  });

  final InteractionDayEntry entry;
  final bool isFirst;
  final bool isLast;
  final bool isInOtherZone;
  final bool isHighlighted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final interaction = entry.interaction;
    final names = [for (final person in entry.people) person.name];
    final title = InteractionLabels.title(interaction.type, names);
    final scores = InteractionLabels.scores(interaction);
    final note = InteractionLabels.note(interaction);
    final tags = interaction.tags.map((t) => t.label).join(' · ');
    final rating = interaction.rating;
    final time = context.formatTime(interaction.moment.wallTime);

    return TimelineRow(
      time: time,
      dot: TimelineDot.ring,
      // Unrated: a quiet ring, so colour always means "how it went".
      dotColor: rating == null
          ? colors.textSecondary
          : colors.mood(rating.value),
      isFirst: isFirst,
      isLast: isLast,
      isHighlighted: isHighlighted,
      onTap: onTap,
      semanticsLabel: [
        '$title at $time',
        ?scores,
        if (tags.isNotEmpty) tags,
        ?note,
      ].join(', '),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PersonAvatarStack(people: entry.people),
              const SizedBox(width: OrbitSpacing.sm),
              Expanded(child: Text(title, style: context.text.titleMedium)),
              if (isInOtherZone) OtherZoneMark(moment: interaction.moment),
            ],
          ),
          if (scores != null)
            Padding(
              padding: const EdgeInsets.only(top: OrbitSpacing.xxs),
              child: Text(
                scores,
                style: context.text.labelMedium?.copyWith(
                  color: colors.textSecondary,
                ),
              ),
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
