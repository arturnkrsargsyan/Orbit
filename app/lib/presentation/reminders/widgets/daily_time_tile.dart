import 'package:material_ui/material_ui.dart';
import 'package:orbit_core/orbit_core.dart';

/// One daily reminder time: tap to change it, or remove it.
class DailyTimeTile extends StatelessWidget {
  const DailyTimeTile({
    required this.time,
    required this.onTap,
    this.onRemove,
    super.key,
  });

  final ReminderTime time;
  final VoidCallback onTap;

  /// Null for the last time left: turn daily reminders off instead.
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) => ListTile(
    leading: const Icon(Icons.schedule),
    title: Text('$time'),
    onTap: onTap,
    trailing: onRemove == null
        ? null
        : IconButton(
            icon: const Icon(Icons.close),
            tooltip: 'Remove $time',
            onPressed: onRemove,
          ),
  );
}
