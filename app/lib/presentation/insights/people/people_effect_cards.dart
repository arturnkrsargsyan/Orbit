import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/insights/people/person_effect_row.dart';
import 'package:orbit/presentation/insights/utils/insight_texts.dart';
import 'package:orbit/presentation/insights/utils/locked_insight.dart';
import 'package:orbit/presentation/insights/widgets/insight_card.dart';
import 'package:orbit/presentation/insights/widgets/locked_insight_row.dart';
import 'package:orbit_core/orbit_core.dart';

/// "Lifts you", "Drains you" and a folded "Steady": people by how your
/// mood changes around time with them. Never "causes" (vault: D014).
abstract final class PeopleEffectCards {
  static List<Widget> of(
    List<PersonEffect> effects,
    Map<String, Person> people,
  ) {
    List<(PersonEffect, Person)> withLift(Lift lift) => [
      for (final effect in effects)
        if (effect.lift == lift)
          if (people[effect.personId] case final person?) (effect, person),
    ];
    final lifts = withLift(Lift.lifts);
    final drains = withLift(Lift.drains);
    final steady = withLift(Lift.steady);
    final locked = effects.where((e) => e.lift == null).length;

    if (lifts.isEmpty && drains.isEmpty && steady.isEmpty) {
      return [
        const LockedInsightRow(
          locked: LockedInsight(
            title: 'Who lifts and drains you',
            needs:
                'Needs ${InsightThresholds.effectMin} interactions with '
                'someone, each with a mood logged before and after',
          ),
        ),
      ];
    }
    return [
      if (lifts.isNotEmpty)
        _EffectCard(
          title: 'Lifts you',
          subtitle: 'Your mood tends to be higher after time with them',
          rows: lifts,
        ),
      if (drains.isNotEmpty)
        _EffectCard(
          title: 'Drains you',
          subtitle: 'Your mood tends to be lower after time with them',
          rows: drains,
        ),
      if (steady.isNotEmpty) _SteadyCard(rows: steady),
      if (locked > 0) _LockedPeopleLine(count: locked),
    ];
  }
}

class _EffectCard extends StatelessWidget {
  const _EffectCard({
    required this.title,
    required this.subtitle,
    required this.rows,
  });

  final String title;
  final String subtitle;
  final List<(PersonEffect, Person)> rows;

  @override
  Widget build(BuildContext context) {
    return InsightCard(
      title: title,
      subtitle: subtitle,
      children: [
        for (final (effect, person) in rows)
          PersonEffectRow(effect: effect, person: person),
      ],
    );
  }
}

/// Folded: about the same before and after says least.
class _SteadyCard extends StatelessWidget {
  const _SteadyCard({required this.rows});

  final List<(PersonEffect, Person)> rows;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        shape: const Border(),
        title: Text(
          'Steady · ${InsightTexts.count(rows.length, 'person', 'people')}',
          style: context.text.titleSmall,
        ),
        subtitle: Text(
          'About the same before and after',
          style: context.text.bodySmall?.copyWith(
            color: context.colors.textSecondary,
          ),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(
          OrbitSpacing.lg,
          0,
          OrbitSpacing.lg,
          OrbitSpacing.lg,
        ),
        children: [
          for (final (effect, person) in rows)
            PersonEffectRow(effect: effect, person: person),
        ],
      ),
    );
  }
}

class _LockedPeopleLine extends StatelessWidget {
  const _LockedPeopleLine({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return LockedInsightRow(
      locked: LockedInsight(
        title: InsightTexts.count(count, 'more person', 'more people'),
        needs:
            'Show once ${InsightThresholds.effectMin} interactions with '
            'each have a mood logged before and after',
      ),
    );
  }
}
