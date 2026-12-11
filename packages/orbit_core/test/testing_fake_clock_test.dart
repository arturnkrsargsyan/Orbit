import 'package:orbit_core/testing.dart';
import 'package:test/test.dart';

void main() {
  test('FakeClock stays put until advanced', () {
    final clock = FakeClock(nowUtc: DateTime.utc(2026, 3, 1, 9));

    expect(clock.nowUtc(), DateTime.utc(2026, 3, 1, 9));
    clock.advance(const Duration(hours: 2));
    expect(clock.nowUtc(), DateTime.utc(2026, 3, 1, 11));
  });

  test('FakeClock stores times in UTC even when given a local time', () {
    final clock = FakeClock(nowUtc: DateTime(2026, 3, 1, 9));

    expect(clock.nowUtc().isUtc, isTrue);
  });
}
