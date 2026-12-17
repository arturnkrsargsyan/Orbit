import 'dart:math';

import 'package:orbit_core/src/domain/moods/mood_entry.dart';
import 'package:orbit_core/src/domain/reminders/planned_reminder.dart';
import 'package:orbit_core/src/domain/reminders/reminder_settings.dart';
import 'package:orbit_core/src/domain/reminders/reminder_time.dart';

/// Works out every mood reminder for the coming days (vault: D047).
///
/// All the logic runs here, when planning, because the phone delivers
/// scheduled notifications while Orbit is closed but won't let a closed app
/// decide at the last moment. The app plans again whenever a mood changes,
/// the settings change or Orbit opens, so the plan is always fresh.
abstract final class ReminderPlanner {
  /// How far ahead: a week keeps well under iOS's 64 waiting notifications.
  static const int planDays = 7;

  /// No reminder this soon after a mood was logged: you just did.
  static const Duration quietAfterMood = Duration(hours: 1);

  /// Check-ins keep this far from each other and from the daily reminders,
  /// so they never bunch up.
  static const Duration checkInSpacing = Duration(hours: 2);

  /// "Did things get better?" comes this long after a low mood.
  static const Duration followUpAfter = Duration(hours: 3);

  /// Scores up to this one count as low.
  static const int lowMoodMax = 3;

  /// Check-ins land on quarter hours: random enough, and tidy to read.
  static const int slotMinutes = 15;

  /// The reminders after [nowUtc], soonest first. [offset] is the phone's
  /// UTC offset now; [latest] is the newest mood, if any.
  static List<PlannedReminder> plan({
    required ReminderSettings settings,
    required DateTime nowUtc,
    required Duration offset,
    MoodEntry? latest,
  }) {
    final now = nowUtc.toUtc();
    final localNow = now.add(offset);
    final today = DateTime.utc(localNow.year, localNow.month, localNow.day);
    final lastMood = latest?.moment.utc;
    final followUp = _followUp(settings, latest, offset);

    bool justLogged(DateTime at) =>
        lastMood != null &&
        !at.isBefore(lastMood) &&
        at.difference(lastMood) < quietAfterMood;

    bool nearFollowUp(DateTime wall) =>
        followUp != null && wall.difference(followUp).abs() < quietAfterMood;

    final found = <({DateTime wall, ReminderKind kind})>[];
    for (var i = 0; i < planDays; i++) {
      final day = today.add(Duration(days: i));
      if (settings.dailyOn) {
        for (final time in settings.dailyTimes.toSet()) {
          found.add((wall: _at(day, time), kind: ReminderKind.daily));
        }
      }
      if (settings.checkInsOn) {
        for (final time in _checkInTimes(day, settings)) {
          final wall = _at(day, time);
          // The follow-up asks the same thing at about the same time.
          if (nearFollowUp(wall)) continue;
          found.add((wall: wall, kind: ReminderKind.checkIn));
        }
      }
    }
    if (followUp != null) {
      found.add((wall: followUp, kind: ReminderKind.followUp));
    }

    final kept = [
      for (final reminder in found)
        if (reminder.wall.subtract(offset).isAfter(now) &&
            (reminder.kind == ReminderKind.followUp ||
                !justLogged(reminder.wall.subtract(offset))))
          reminder,
    ]..sort((a, b) => a.wall.compareTo(b.wall));
    return [
      for (final (index, reminder) in kept.indexed)
        PlannedReminder(
          id: index + 1,
          at: reminder.wall.subtract(offset),
          kind: reminder.kind,
          wallTime: reminder.wall,
        ),
    ];
  }

  /// The wall-clock moment of [time] on [day] (both flagged UTC).
  static DateTime _at(DateTime day, ReminderTime time) =>
      day.add(Duration(minutes: time.minuteOfDay));

  /// When to ask "did it get better?" on the wall clock, or `null`. Never
  /// at night: before your day starts it waits for the start; after your
  /// day ends it's dropped, as the next reminder asks anyway.
  static DateTime? _followUp(
    ReminderSettings settings,
    MoodEntry? latest,
    Duration offset,
  ) {
    if (!settings.followUpOn || latest == null) return null;
    if (latest.score.value > lowMoodMax) return null;
    final wall = latest.moment.utc.add(followUpAfter).add(offset);
    final minute = wall.hour * Duration.minutesPerHour + wall.minute;
    final day = _yourDay(settings);
    if (minute > day.end.minuteOfDay) return null;
    if (minute >= day.start.minuteOfDay) return wall;
    return _at(DateTime.utc(wall.year, wall.month, wall.day), day.start);
  }

  /// Your waking day, as your reminder times describe it: from the earliest
  /// to the latest of the check-in window and the daily times.
  static ({ReminderTime start, ReminderTime end}) _yourDay(
    ReminderSettings settings,
  ) {
    final times = [
      settings.windowStart,
      settings.windowEnd,
      ...settings.dailyTimes,
    ]..sort();
    return (start: times.first, end: times.last);
  }

  /// [ReminderSettings.checkInsPerDay] random times in the window on [day],
  /// spaced out. Seeded by the date, so planning again keeps the same times
  /// instead of moving them every time Orbit opens.
  static List<ReminderTime> _checkInTimes(
    DateTime day,
    ReminderSettings settings,
  ) {
    final start = settings.windowStart.minuteOfDay;
    final end = settings.windowEnd.minuteOfDay;
    if (end <= start) return const [];
    final count = settings.checkInsPerDay.clamp(
      ReminderSettings.minCheckInsPerDay,
      ReminderSettings.maxCheckInsPerDay,
    );
    final random = Random(_dateSeed(day));
    final slots = [for (var m = start; m <= end; m += slotMinutes) m]
      ..shuffle(random);
    final avoid = settings.dailyOn
        ? [for (final time in settings.dailyTimes) time.minuteOfDay]
        : const <int>[];
    final spacing = checkInSpacing.inMinutes;
    final picked = <int>[];
    for (final slot in slots) {
      if (picked.length == count) break;
      final clear = [
        ...picked,
        ...avoid,
      ].every((other) => (slot - other).abs() >= spacing);
      if (clear) picked.add(slot);
    }
    picked.sort();
    return [for (final m in picked) ReminderTime.fromMinuteOfDay(m)];
  }

  /// 2026-12-17 → 20261217.
  static int _dateSeed(DateTime day) =>
      day.year * 10000 + day.month * 100 + day.day;
}
