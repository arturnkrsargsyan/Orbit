import 'package:flutter_test/flutter_test.dart';
import 'package:orbit/application/reminders/reminder_words.dart';
import 'package:orbit_core/orbit_core.dart';

void main() {
  PlannedReminder reminder(ReminderKind kind, {int id = 1, int hour = 9}) =>
      PlannedReminder(
        id: id,
        at: DateTime.utc(2026, 12, 17, hour),
        kind: kind,
        wallTime: DateTime(2026, 12, 17, hour),
      );

  test('keeps the id and time of the plan', () {
    final message = ReminderWords.message(reminder(ReminderKind.daily, id: 7));

    expect(message.id, 7);
    expect(message.at, DateTime.utc(2026, 12, 17, 9));
  });

  test('the wording changes from one reminder to the next', () {
    final titles = {
      for (var id = 1; id <= 3; id++)
        ReminderWords.message(reminder(ReminderKind.checkIn, id: id)).title,
    };

    expect(titles, hasLength(3));
  });

  test('says the part of the day', () {
    String title(int hour) =>
        ReminderWords.message(reminder(ReminderKind.daily, id: 1, hour: hour))
            .title;

    expect(title(9), contains('morning'));
    expect(title(14), contains('afternoon'));
    expect(title(21), contains('evening'));
  });

  test('the follow-up asks about earlier without saying the score', () {
    final message = ReminderWords.message(reminder(ReminderKind.followUp));

    expect(message.title, contains('since earlier'));
    expect(message.title + message.body, isNot(matches(RegExp(r'\d'))));
  });
}
