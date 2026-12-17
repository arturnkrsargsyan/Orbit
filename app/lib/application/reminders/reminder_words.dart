import 'package:orbit/application/reminders/reminder_notifications.dart';
import 'package:orbit_core/orbit_core.dart';

/// What a reminder says (vault: D047). The wording changes from one to the
/// next so it doesn't feel like an alarm, and never shows a score: it sits
/// on the lock screen.
abstract final class ReminderWords {
  /// Before this hour it's morning, before [_eveningFrom] afternoon.
  static const int _afternoonFrom = 12;
  static const int _eveningFrom = 18;

  static const String _logBody = 'Tap to log your mood.';

  static ReminderMessage message(PlannedReminder reminder) {
    final period = _period(reminder.wallTime.hour);
    final titles = switch (reminder.kind) {
      ReminderKind.daily => [
        'How are you feeling?',
        'How’s your $period going?',
        'Time for a quick check-in',
      ],
      ReminderKind.checkIn => [
        'How are you feeling right now?',
        'Quick check-in: how’s your mood?',
        'How’s the $period going?',
      ],
      ReminderKind.followUp => ['Did things get better since earlier?'],
    };
    return ReminderMessage(
      id: reminder.id,
      at: reminder.at,
      title: titles[reminder.id % titles.length],
      body: reminder.kind == ReminderKind.followUp
          ? 'Tap to log how you feel now.'
          : _logBody,
    );
  }

  static String _period(int hour) {
    if (hour < _afternoonFrom) return 'morning';
    if (hour < _eveningFrom) return 'afternoon';
    return 'evening';
  }
}
