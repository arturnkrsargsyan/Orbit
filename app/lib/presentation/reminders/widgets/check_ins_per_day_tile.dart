import 'package:material_ui/material_ui.dart';
import 'package:orbit_core/orbit_core.dart';

/// How many random check-ins a day: 1, 2 or 3.
class CheckInsPerDayTile extends StatelessWidget {
  const CheckInsPerDayTile({
    required this.count,
    required this.onChanged,
    super.key,
  });

  final int count;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => ListTile(
    leading: const Icon(Icons.repeat),
    title: const Text('A day'),
    trailing: SegmentedButton<int>(
      showSelectedIcon: false,
      segments: [
        for (
          var n = ReminderSettings.minCheckInsPerDay;
          n <= ReminderSettings.maxCheckInsPerDay;
          n++
        )
          ButtonSegment(value: n, label: Text('$n')),
      ],
      selected: {count},
      onSelectionChanged: (selection) => onChanged(selection.single),
    ),
  );
}
