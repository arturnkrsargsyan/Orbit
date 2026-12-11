import 'package:orbit_core/src/infrastructure/core/system_clock.dart';
import 'package:test/test.dart';

void main() {
  const clock = SystemClock();

  test('nowUtc is in UTC and close to the device time', () {
    final now = clock.nowUtc();

    expect(now.isUtc, isTrue);
    expect(
      now.difference(DateTime.now().toUtc()).abs(),
      lessThan(const Duration(seconds: 1)),
    );
  });

  test('currentUtcOffset matches the device time zone', () {
    expect(clock.currentUtcOffset(), DateTime.now().timeZoneOffset);
  });
}
