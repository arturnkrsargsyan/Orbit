import 'package:flutter_test/flutter_test.dart';
import 'package:orbit/presentation/reminders/reminder_labels.dart';
import 'package:orbit_core/orbit_core.dart';

void main() {
  test('the row counts what comes on a usual day', () {
    // Two daily times and two check-ins unless changed.
    const all = ReminderSettings(dailyOn: true, checkInsOn: true);
    expect(ReminderLabels.summary(const ReminderSettings()), 'Off');
    expect(
      ReminderLabels.summary(const ReminderSettings(dailyOn: true)),
      '${all.dailyTimes.length} a day',
    );
    expect(
      ReminderLabels.summary(all),
      '${all.dailyTimes.length + all.checkInsPerDay} a day',
    );
    expect(
      ReminderLabels.summary(const ReminderSettings(followUpOn: true)),
      'On',
    );
  });
}
