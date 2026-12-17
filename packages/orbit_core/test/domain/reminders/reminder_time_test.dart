import 'package:orbit_core/orbit_core.dart';
import 'package:test/test.dart';

void main() {
  test('reads as hours and minutes', () {
    const time = ReminderTime.hm(9, 5);

    expect(time.minuteOfDay, 545);
    expect(time.hour, 9);
    expect(time.minute, 5);
    expect('$time', '09:05');
  });

  test('is stored as minutes since midnight', () {
    expect(ReminderTime.fromMinuteOfDay(1260), const ReminderTime.hm(21, 0));
    expect(() => ReminderTime.fromMinuteOfDay(-1), throwsRangeError);
    expect(
      () => ReminderTime.fromMinuteOfDay(Duration.minutesPerDay),
      throwsRangeError,
    );
  });

  test('orders by time of day', () {
    final times = [const ReminderTime.hm(21, 0), const ReminderTime.hm(9, 0)]
      ..sort();

    expect(times.first, const ReminderTime.hm(9, 0));
  });
}
