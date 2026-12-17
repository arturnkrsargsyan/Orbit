import 'package:material_ui/material_ui.dart';
import 'package:orbit_core/orbit_core.dart';

/// The time picker for a reminder; null if dismissed.
Future<ReminderTime?> pickReminderTime(
  BuildContext context, {
  required ReminderTime initial,
  required String helpText,
}) async {
  final picked = await showTimePicker(
    context: context,
    initialTime: TimeOfDay(hour: initial.hour, minute: initial.minute),
    helpText: helpText,
  );
  return picked == null ? null : ReminderTime.hm(picked.hour, picked.minute);
}
