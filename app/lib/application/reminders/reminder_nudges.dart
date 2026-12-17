import 'package:injectable/injectable.dart';
import 'package:orbit/application/reminders/reminder_notifications.dart';
import 'package:orbit/application/reminders/reminder_scheduler.dart';
import 'package:orbit_core/orbit_core.dart';

/// The one-time "want reminders?" suggestion (vault: D047).
@injectable
class ReminderNudges {
  ReminderNudges(this._settings, this._notifications, this._scheduler);

  final ISettingsRepository _settings;
  final ReminderNotifications _notifications;
  final ReminderScheduler _scheduler;

  /// Every kind on, with the default times.
  static const ReminderSettings allOn = ReminderSettings(
    dailyOn: true,
    checkInsOn: true,
    followUpOn: true,
  );

  /// After the widget's suggestion (3 moods, D043), so the two don't meet.
  static const int suggestAfterMoods = 5;

  /// Whether to suggest reminders now; [moodCount] is how many moods there
  /// are.
  Future<bool> shouldSuggest({required int moodCount}) async {
    if (!_notifications.isSupported || moodCount < suggestAfterMoods) {
      return false;
    }
    // Unreadable: better quiet than asking again and again.
    final settings = (await _settings.getReminderSettings()).toNullable();
    return settings != null && !settings.suggested && !settings.anyOn;
  }

  /// "Not now": never asked again; Settings has the switches.
  Future<void> decline() => _save((s) => s.copyWith(suggested: true));

  /// "Turn on", once the phone allows notifications: the kinds in
  /// [choice] (the welcome lets you pick), or every kind with its defaults.
  /// False if the phone doesn't allow them.
  Future<bool> accept({ReminderSettings? choice}) async {
    if (!await _notifications.requestPermission()) {
      await decline();
      return false;
    }
    await _save((s) => (choice ?? allOn).copyWith(suggested: true));
    await _scheduler.replan();
    return true;
  }

  Future<void> _save(ReminderSettings Function(ReminderSettings) change) async {
    final settings = (await _settings.getReminderSettings()).toNullable();
    if (settings == null) return;
    await _settings.setReminderSettings(change(settings));
  }
}
