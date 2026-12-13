import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/interactions/person_interactions_watcher/person_interactions_watcher_cubit.dart';
import 'package:orbit/application/plans/person_plans_watcher/person_plans_watcher_cubit.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/people/widgets/person_section.dart';
import 'package:orbit/presentation/plans/widgets/plan_actions.dart';
import 'package:orbit/presentation/plans/widgets/plan_sheet.dart';
import 'package:orbit/presentation/plans/widgets/plan_tile.dart';
import 'package:orbit_core/orbit_core.dart';

/// Plans with this person: open ones first, then what became of earlier
/// ones, with "Add plan" (Stage 07 answers).
///
/// Stateful for one thing: whether all of the history is shown.
class PersonPlansSection extends StatefulWidget {
  const PersonPlansSection({
    required this.person,
    required this.today,
    super.key,
  });

  final Person person;
  final LocalDate today;

  /// Ended plans shown before "Show more": enough to remember, not a list
  /// to scroll past every visit.
  static const int historyCount = 3;

  @override
  State<PersonPlansSection> createState() => _PersonPlansSectionState();
}

class _PersonPlansSectionState extends State<PersonPlansSection> {
  bool _allHistory = false;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<PersonPlansWatcherCubit>().state;
    if (state.status != PersonPlansStatus.success) {
      return const SizedBox.shrink();
    }
    final interactions = context.watch<PersonInteractionsWatcherCubit>().state;
    final person = widget.person;
    final open = state.open;
    final history = state.history;
    final shownHistory = _allHistory
        ? history
        : history.take(PersonPlansSection.historyCount).toList();
    final hidden = history.length - shownHistory.length;

    Widget tile(Plan plan) {
      final linked = interactions.interactions
          .where((i) => i.id == plan.interactionId)
          .firstOrNull;
      return PlanTile(
        plan: plan,
        people: interactions.people,
        today: widget.today,
        hidePersonId: person.id,
        rating: linked?.rating,
        onTap: () => openPlanActions(context, plan, linked: linked),
      );
    }

    return PersonSection(
      title: 'Plans',
      children: [
        if (open.isEmpty && history.isEmpty)
          Text(
            'No plans yet',
            style: context.text.bodyMedium?.copyWith(
              color: context.colors.textSecondary,
            ),
          ),
        if (open.isNotEmpty) Column(children: [for (final p in open) tile(p)]),
        if (shownHistory.isNotEmpty)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Earlier',
                style: context.text.labelMedium?.copyWith(
                  color: context.colors.textSecondary,
                ),
              ),
              for (final plan in shownHistory) tile(plan),
              if (hidden > 0)
                TextButton(
                  onPressed: () => setState(() => _allHistory = true),
                  child: Text('Show $hidden more'),
                ),
            ],
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => showPlanSheet(context, personId: person.id),
            icon: const Icon(Icons.add),
            label: const Text('Add plan'),
          ),
        ),
      ],
    );
  }
}
