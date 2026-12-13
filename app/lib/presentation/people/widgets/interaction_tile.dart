import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/core/ui/widgets/score_dot.dart';
import 'package:orbit/presentation/core/utils/date_labels.dart';
import 'package:orbit/presentation/interactions/utils/interaction_labels.dart';
import 'package:orbit_core/orbit_core.dart';

/// One interaction in the list: when, what kind and with whom else, how it
/// went, and the note that matters.
class InteractionTile extends StatelessWidget {
  const InteractionTile({
    super.key,
    required this.interaction,
    required this.others,
    required this.today,
    required this.onTap,
  });

  final Interaction interaction;

  /// Everyone else who was there.
  final List<String> others;
  final LocalDate today;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final moment = interaction.moment;
    final when =
        '${DateLabels.shortDay(moment.date, today)} · '
        '${context.formatTime(moment.wallTime)}';
    final title = InteractionLabels.title(interaction.type, others);
    final scores = InteractionLabels.scores(interaction);
    final note = InteractionLabels.note(interaction);
    final rating = interaction.rating;

    return Semantics(
      button: true,
      label: [when, title, ?scores, ?note].join(', '),
      hint: 'Edit',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: OrbitRadii.mdAll,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: OrbitSpacing.xs),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: OrbitSpacing.xxs),
                child: Icon(
                  InteractionLabels.icon(interaction.type),
                  size: 20,
                  color: colors.textSecondary,
                ),
              ),
              const SizedBox(width: OrbitSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      when,
                      style: context.text.labelMedium?.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                    Text(title, style: context.text.titleSmall),
                    if (scores != null)
                      Text(
                        scores,
                        style: context.text.bodySmall?.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    if (note != null)
                      Text(
                        note,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: context.text.bodyMedium,
                      ),
                  ],
                ),
              ),
              if (rating != null)
                Padding(
                  padding: const EdgeInsets.only(
                    left: OrbitSpacing.sm,
                    top: OrbitSpacing.xs,
                  ),
                  child: ScoreDot(score: rating),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
