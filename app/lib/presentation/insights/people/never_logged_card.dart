import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/insights/insights_watcher/insights_watcher_cubit.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/core/ui/widgets/score_picker.dart';
import 'package:orbit/presentation/insights/widgets/insight_card.dart';
import 'package:orbit/presentation/insights/widgets/person_link.dart';
import 'package:orbit_core/orbit_core.dart';

/// Close people with nothing logged yet. By default only closeness 7 and
/// up; the icon by the number opens the score picker to change that, and
/// picking closes it (Stage 08 answers).
class NeverLoggedCard extends StatelessWidget {
  const NeverLoggedCard({
    required this.people,
    required this.minCloseness,
    super.key,
  });

  /// Closest first.
  final List<Person> people;
  final int minCloseness;

  Future<void> _pickCloseness(BuildContext context) async {
    final cubit = context.read<InsightsWatcherCubit>();
    final picked = await showDialog<Score>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Show people this close and up'),
        // Less margin than usual: ten numbers in a row need the width on a
        // phone.
        insetPadding: const EdgeInsets.all(OrbitSpacing.lg),
        contentPadding: const EdgeInsets.fromLTRB(
          OrbitSpacing.md,
          OrbitSpacing.lg,
          OrbitSpacing.md,
          OrbitSpacing.xl,
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: ScorePicker(
            palette: ScorePalette.accent,
            name: 'Closeness',
            lowLabel: 'Distant',
            highLabel: 'Very close',
            selected: Score(minCloseness),
            onPicked: (score) => Navigator.of(dialogContext).pop(score),
          ),
        ),
      ),
    );
    if (picked != null) cubit.setNeverLoggedMinCloseness(picked.value);
  }

  @override
  Widget build(BuildContext context) {
    return InsightCard(
      title: 'Never logged',
      subtitle: minCloseness == Score.min
          ? 'Everyone'
          : 'Closeness $minCloseness and up',
      trailing: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('${people.length}', style: context.text.titleMedium),
            IconButton(
              tooltip: 'Closeness filter',
              icon: const Icon(Icons.tune),
              onPressed: () => _pickCloseness(context),
            ),
          ],
        ),
      ],
      children: [
        if (people.isEmpty)
          Text(
            minCloseness == Score.min
                ? 'You’ve logged something with everyone.'
                : 'You’ve logged something with everyone this close.',
            style: context.text.bodyMedium?.copyWith(
              color: context.colors.textSecondary,
            ),
          )
        else
          for (final person in people)
            PersonLink(
              person: person,
              trailing: Padding(
                padding: const EdgeInsets.only(left: OrbitSpacing.sm),
                child: Text(
                  'closeness ${person.closeness.value}',
                  style: context.text.bodySmall?.copyWith(
                    color: context.colors.textSecondary,
                  ),
                ),
              ),
            ),
      ],
    );
  }
}
