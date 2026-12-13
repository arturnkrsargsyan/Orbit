import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/utils/date_labels.dart';
import 'package:orbit/presentation/plans/utils/plan_labels.dart';
import 'package:orbit_core/orbit_core.dart';

/// "Ani's birthday · in 5 days" with "Plan something": a birthday nobody
/// has planned for yet.
class BirthdayTile extends StatelessWidget {
  const BirthdayTile({
    required this.person,
    required this.date,
    required this.today,
    required this.onPlan,
    super.key,
  });

  final Person person;
  final LocalDate date;
  final LocalDate today;
  final VoidCallback onPlan;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(Icons.cake_outlined, color: colors.accent),
      title: Text(
        PlanLabels.birthday(person.name),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        '${DateLabels.compactDate(date, today)} · '
        '${PlanLabels.inDays(today.daysUntil(date))}',
        style: TextStyle(color: colors.textSecondary),
      ),
      trailing: TextButton(
        onPressed: onPlan,
        child: const Text('Plan something'),
      ),
    );
  }
}
