import 'package:orbit_core/orbit_core.dart';

/// Wording for reminders in Settings (vault: D047, D056).
abstract final class ReminderLabels {
  /// How many come on a usual day: "2 a day". The one after a low mood
  /// can't be counted ahead, so alone it's just "On".
  static String summary(ReminderSettings settings) {
    if (!settings.anyOn) return 'Off';
    final aDay =
        (settings.dailyOn ? settings.dailyTimes.length : 0) +
        (settings.checkInsOn ? settings.checkInsPerDay : 0);
    return aDay == 0 ? 'On' : '$aDay a day';
  }
}
