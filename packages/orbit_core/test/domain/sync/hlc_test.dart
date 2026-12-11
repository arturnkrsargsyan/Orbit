import 'package:orbit_core/src/domain/sync/hlc.dart';
import 'package:orbit_core/testing.dart';
import 'package:test/test.dart';

void main() {
  group('Hlc', () {
    test('text form round-trips', () {
      const hlc = Hlc(millis: 1765432100000, counter: 7, node: 'device-a');
      expect(hlc.toString(), '001765432100000-00007-device-a');
      expect(Hlc.parse(hlc.toString()), hlc);
    });

    test('text order matches value order', () {
      final values = [
        const Hlc(millis: 2, counter: 0, node: 'a'),
        const Hlc(millis: 1, counter: 10, node: 'a'),
        const Hlc(millis: 1, counter: 9, node: 'b'),
        const Hlc(millis: 1, counter: 9, node: 'a'),
        const Hlc(millis: 100000, counter: 0, node: 'a'),
      ];
      final byValue = [...values]..sort();
      final byText = [...values]
        ..sort((x, y) => x.toString().compareTo(y.toString()));
      expect(byText, byValue);
    });

    test('tryParse returns null for bad input', () {
      expect(Hlc.tryParse(null), isNull);
      expect(Hlc.tryParse('nonsense'), isNull);
    });
  });

  group('HlcClock', () {
    late FakeClock clock;
    late HlcClock hlc;

    setUp(() {
      clock = FakeClock(nowUtc: DateTime.utc(2026, 12, 11, 10));
      hlc = HlcClock(clock: clock, node: 'me');
    });

    test('uses wall time and counts within the same millisecond', () {
      final first = hlc.tick();
      final second = hlc.tick();
      expect(first.millis, clock.nowUtc().millisecondsSinceEpoch);
      expect(first.counter, 0);
      expect(second.counter, 1);
      expect(second > first, isTrue);
    });

    test('stays increasing when the device clock goes back', () {
      final before = hlc.tick();
      clock.setNow(DateTime.utc(2026, 12, 11, 9));
      final after = hlc.tick();
      expect(after > before, isTrue);
      expect(after.millis, before.millis);
    });

    test('resets the counter when wall time moves forward', () {
      hlc
        ..tick()
        ..tick();
      clock.advance(const Duration(milliseconds: 1));
      expect(hlc.tick().counter, 0);
    });

    test('continues after a stored value from the future', () {
      final stored = Hlc(
        millis: clock.nowUtc().millisecondsSinceEpoch + 60000,
        counter: 3,
        node: 'me',
      );
      final resumed = HlcClock(clock: clock, node: 'me', last: stored);
      expect(resumed.tick() > stored, isTrue);
    });

    test('receive orders later local changes after the remote one', () {
      final remote = Hlc(
        millis: clock.nowUtc().millisecondsSinceEpoch + 5000,
        counter: 4,
        node: 'other',
      );
      final merged = hlc.receive(remote);
      expect(merged > remote, isTrue);
      expect(hlc.tick() > merged, isTrue);
    });
  });
}
