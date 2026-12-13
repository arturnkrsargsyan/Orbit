import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/plans/coming_up.dart';
import 'package:orbit/presentation/plans/widgets/birthday_tile.dart';
import 'package:orbit/presentation/plans/widgets/plan_actions.dart';
import 'package:orbit/presentation/plans/widgets/plan_sheet.dart';
import 'package:orbit/presentation/plans/widgets/plan_tile.dart';
import 'package:orbit_core/orbit_core.dart';

/// One line of Coming up: a plan opens its actions, a birthday offers to
/// plan something on the day.
class ComingUpItemTile extends StatelessWidget {
  const ComingUpItemTile({
    required this.item,
    required this.people,
    required this.today,
    super.key,
  });

  final ComingUpItem item;
  final Map<String, Person> people;
  final LocalDate today;

  @override
  Widget build(BuildContext context) => switch (item) {
    PlanComingUp(:final plan) => PlanTile(
      plan: plan,
      people: people,
      today: today,
      onTap: () => openPlanActions(context, plan),
    ),
    BirthdayComingUp(:final person, :final sortDate) => BirthdayTile(
      person: person,
      date: sortDate,
      today: today,
      onPlan: () => showPlanSheet(
        context,
        personId: person.id,
        when: PlanWhen.onDay(sortDate),
      ),
    ),
  };
}
