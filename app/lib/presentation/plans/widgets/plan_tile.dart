import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/plans/utils/plan_labels.dart';
import 'package:orbit_core/orbit_core.dart';

/// One plan as a row: what, when and with whom, and how it ended. A cake
/// when it falls on one of its people's birthday. Ended plans are greyed:
/// history, not a to-do.
class PlanTile extends StatelessWidget {
  const PlanTile({
    required this.plan,
    required this.people,
    required this.today,
    required this.onTap,
    this.hidePersonId,
    this.rating,
    super.key,
  });

  final Plan plan;

  /// Everyone, archived included, by id: for names and birthdays.
  final Map<String, Person> people;
  final LocalDate today;
  final VoidCallback onTap;

  /// Left out of "with …" (on their own page, it goes without saying).
  final String? hidePersonId;

  /// How the logged interaction went, when there is one.
  final Score? rating;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final ended = !plan.isOpen;
    final stillOpen = plan.isOpen && plan.when.hasPassed(today);
    final birthday = PlanLabels.birthdayOf(plan, people);
    final names = [
      for (final id in plan.personIds)
        if (id != hidePersonId) ?people[id]?.name,
    ]..sort();

    final details = [
      if (stillOpen) 'Still open',
      PlanLabels.when(plan.when, today),
      if (names.isNotEmpty) 'with ${PlanLabels.people(names)}',
      if (plan.status == PlanStatus.done && plan.interactionId != null)
        PlanLabels.logged(rating)
      else if (ended)
        PlanLabels.status(plan.status),
    ].join(' · ');

    final icon = switch (plan.status) {
      _ when birthday != null => Icons.cake_outlined,
      PlanStatus.open => stillOpen ? Icons.schedule : Icons.event_outlined,
      PlanStatus.done => Icons.check_circle_outline,
      PlanStatus.didntHappen => Icons.remove_circle_outline,
    };
    final muted = colors.textSecondary;

    return ListTile(
      contentPadding: EdgeInsets.zero,
      onTap: onTap,
      leading: Icon(icon, color: ended ? muted : colors.accent),
      title: Text(
        plan.title,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: ended ? TextStyle(color: muted) : null,
      ),
      subtitle: Text(details, style: TextStyle(color: muted)),
    );
  }
}
