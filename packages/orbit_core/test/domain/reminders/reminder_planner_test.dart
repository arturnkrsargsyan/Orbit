import 'package:orbit_core/orbit_core.dart';
import 'package:test/test.dart';

/// Yerevan: wall clock = UTC + 4 h.
const offset = Duration(hours: 4);

/// A wall-clock moment on 17 Dec 2026 (or [day]) as the UTC instant.
DateTime local(int hour, [int minute = 0, int day = 17]) =>
    DateTime.utc(2026, 12, day, hour, minute).subtract(offset);

MoodEntry moodAt(DateTime utc, int score) => MoodEntry(
  id: 'm',
  moment: LocalMoment(utc: utc, offset: offset),
  score: Score(score),
);

List<PlannedReminder> plan(
  ReminderSettings settings, {
  required DateTime now,
  MoodEntry? latest,
}) => ReminderPlanner.plan(
  settings: settings,
  nowUtc: now,
  offset: offset,
  latest: latest,
);

int minuteOf(PlannedReminder r) => r.wallTime.hour * 60 + r.wallTime.minute;

void main() {
  const daily = ReminderSettings(dailyOn: true);
  const checkIns = ReminderSettings(checkInsOn: true);
  const followUp = ReminderSettings(followUpOn: true);

  test('nothing is planned while every kind is off', () {
    expect(plan(const ReminderSettings(), now: local(8)), isEmpty);
  });

  group('daily reminders', () {
    test('come at the chosen times for a week', () {
      final reminders = plan(daily, now: local(8));

      expect(reminders, hasLength(ReminderPlanner.planDays * 2));
      expect(reminders.first.at, local(9));
      expect(reminders.first.wallTime.hour, 9);
      expect(reminders[1].at, local(21));
      expect(reminders.last.at, local(21, 0, 23));
      expect(reminders.map((r) => r.kind).toSet(), {ReminderKind.daily});
    });

    test('times already past today wait for tomorrow', () {
      final reminders = plan(daily, now: local(22));

      expect(reminders.first.at, local(9, 0, 18));
      expect(reminders, hasLength((ReminderPlanner.planDays - 1) * 2));
    });

    test('are skipped within an hour after a logged mood', () {
      final reminders = plan(
        daily,
        now: local(8, 40),
        latest: moodAt(local(8, 30), 7),
      );

      expect(reminders.first.at, local(21));
    });

    test('still come when the mood was over an hour before', () {
      final reminders = plan(
        daily,
        now: local(7, 45),
        latest: moodAt(local(7, 30), 7),
      );

      expect(reminders.first.at, local(9));
    });
  });

  group('random check-ins', () {
    test('come as many times a day as chosen, inside the window', () {
      final reminders = plan(checkIns, now: local(0, 1));

      expect(reminders, hasLength(ReminderPlanner.planDays * 2));
      for (final r in reminders) {
        expect(r.kind, ReminderKind.checkIn);
        expect(minuteOf(r), inInclusiveRange(10 * 60, 20 * 60));
        expect(r.wallTime.minute % ReminderPlanner.slotMinutes, 0);
      }
    });

    test('keep two hours from each other', () {
      final reminders = plan(
        checkIns.copyWith(checkInsPerDay: 3),
        now: local(0, 1),
      );

      for (var i = 1; i < reminders.length; i++) {
        final a = reminders[i - 1];
        final b = reminders[i];
        if (a.wallTime.day != b.wallTime.day) continue;
        expect(
          b.at.difference(a.at),
          greaterThanOrEqualTo(ReminderPlanner.checkInSpacing),
        );
      }
    });

    test('keep two hours from the daily reminders', () {
      final reminders = plan(
        checkIns.copyWith(dailyOn: true),
        now: local(0, 1),
      ).where((r) => r.kind == ReminderKind.checkIn);

      for (final r in reminders) {
        expect(minuteOf(r), inInclusiveRange(11 * 60, 19 * 60));
      }
    });

    test('stay at the same times when planned again', () {
      List<DateTime> tomorrow(DateTime now) => [
        for (final r in plan(checkIns, now: now))
          if (r.wallTime.day == 18) r.at,
      ];

      expect(tomorrow(local(8)), tomorrow(local(9, 30)));
    });

    test('one due within the hour after a logged mood is dropped', () {
      final first = plan(checkIns, now: local(0, 1)).first.at;
      final logged = first.subtract(const Duration(minutes: 30));

      final reminders = plan(
        checkIns,
        now: logged.add(const Duration(minutes: 1)),
        latest: moodAt(logged, 6),
      );

      expect(reminders.map((r) => r.at), isNot(contains(first)));
    });

    test('none when the window ends before it starts', () {
      final reminders = plan(
        checkIns.copyWith(
          windowStart: const ReminderTime.hm(20, 0),
          windowEnd: const ReminderTime.hm(10, 0),
        ),
        now: local(8),
      );

      expect(reminders, isEmpty);
    });
  });

  group('follow-up after a low mood', () {
    test('asks three hours after a mood of 3 or less', () {
      final reminders = plan(
        followUp,
        now: local(13, 5),
        latest: moodAt(local(13), 2),
      );

      expect(reminders, hasLength(1));
      expect(reminders.single.kind, ReminderKind.followUp);
      expect(reminders.single.at, local(16));
    });

    test('not after a mood above 3', () {
      final reminders = plan(
        followUp,
        now: local(13, 5),
        latest: moodAt(local(13), 4),
      );

      expect(reminders, isEmpty);
    });

    test('not once it is past', () {
      final reminders = plan(
        followUp,
        now: local(16, 5),
        latest: moodAt(local(13), 2),
      );

      expect(reminders, isEmpty);
    });

    test('dropped when it would come after your day ends', () {
      // Your day ends at 21:00, the latest daily time.
      final reminders = plan(
        followUp,
        now: local(19, 5),
        latest: moodAt(local(19), 1),
      );

      expect(reminders, isEmpty);
    });

    test('waits for your day to start when it would come at night', () {
      // Your day starts at 09:00, the earliest daily time.
      final reminders = plan(
        followUp,
        now: local(4, 10),
        latest: moodAt(local(4), 3),
      );

      expect(reminders.single.at, local(9));
    });

    test('takes the place of a check-in at about the same time', () {
      final settings = followUp.copyWith(
        checkInsOn: true,
        checkInsPerDay: 1,
        windowStart: const ReminderTime.hm(15, 30),
        windowEnd: const ReminderTime.hm(16, 30),
      );

      final today = plan(
        settings,
        now: local(13, 5),
        latest: moodAt(local(13), 2),
      ).where((r) => r.wallTime.day == 17);

      expect(today.map((r) => r.kind), [ReminderKind.followUp]);
    });
  });

  test('ids are unique and reminders come soonest first', () {
    final reminders = plan(
      const ReminderSettings(dailyOn: true, checkInsOn: true, followUpOn: true),
      now: local(13, 5),
      latest: moodAt(local(13), 2),
    );

    expect(reminders.map((r) => r.id).toSet(), hasLength(reminders.length));
    final times = reminders.map((r) => r.at).toList();
    expect(times, [...times]..sort());
  });
}
