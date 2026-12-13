import 'package:orbit_core/orbit_core.dart';
import 'package:test/test.dart';

import 'fixtures.dart';

void main() {
  PersonRhythm rhythmOf(List<int> daysAgoList) => PersonRhythm.of('ben', [
    for (final d in daysAgoList) talk(daysAgo(d), {'ben'}),
  ], today: today);

  test('the usual gap is the middle one; one day counts once', () {
    // Gaps 10, 10, 30 (and a second talk on one day).
    final rhythm = rhythmOf([50, 40, 40, 30, 0]).rhythm.value!;
    expect(rhythm.usualGapDays, 10);
    expect(rhythm.daysSinceLast, 0);
    expect(rhythm.isDrifting, isFalse);
  });

  test('locked until 4 days met', () {
    final locked = rhythmOf([30, 20, 20, 10]).rhythm;
    expect(locked.isLocked, isTrue);
    expect(locked.remaining, 1);
  });

  test('drifting: twice the usual gap and at least 14 days', () {
    // Every 10 days, last seen 20 days ago.
    expect(rhythmOf([50, 40, 30, 20]).rhythm.value!.isDrifting, isTrue);
    expect(rhythmOf([49, 39, 29, 19]).rhythm.value!.isDrifting, isFalse);
    // Every 3 days, last seen 10 days ago: past the usual, but not 14.
    expect(rhythmOf([19, 16, 13, 10]).rhythm.value!.isDrifting, isFalse);
  });

  group('frequency', () {
    test('the last 30 days against the usual per 30 days', () {
      final frequency = PersonFrequency.of('ben', [
        // 6 in the 81 days from the first one to the last 30 days.
        for (var d = 35; d < 120; d += 15) talk(daysAgo(d), {'ben'}),
        talk(daysAgo(3), {'ben'}),
      ], today: today);
      expect(frequency.recent, 1);
      expect(frequency.usualPerPeriod, closeTo(6 / (81 / 30), 0.001));
      expect(frequency.isLessThanUsual, isTrue);
    });

    test('no usual without 60 days of history', () {
      final frequency = PersonFrequency.of('ben', [
        talk(daysAgo(70), {'ben'}),
        talk(daysAgo(3), {'ben'}),
      ], today: today);
      expect(frequency.usualPerPeriod, isNull);
      expect(frequency.isLessThanUsual, isNull);
    });
  });
}
