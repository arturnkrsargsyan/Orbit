import 'package:orbit_core/orbit_core.dart';
import 'package:orbit_core/testing.dart';
import 'package:test/test.dart';

void main() {
  group('Score', () {
    test('accepts 1–10 and rejects the rest', () {
      expect(Score.validate(1).isRight(), isTrue);
      expect(Score.validate(10).isRight(), isTrue);
      expect(
        Score.validate(0).getLeft().toNullable(),
        isA<ValidationFailure>(),
      );
      expect(Score.validate(11).isLeft(), isTrue);
      expect(() => Score(0), throwsRangeError);
    });

    test('compares by value', () {
      expect(Score(3), Score(3));
      expect(Score(3).compareTo(Score(7)), lessThan(0));
    });
  });

  group('LocalDate', () {
    test('normalises overflow and counts days', () {
      expect(LocalDate(2026, 1, 32), LocalDate(2026, 2, 1));
      expect(LocalDate(2026, 12, 31).addDays(1), LocalDate(2027, 1, 1));
      expect(LocalDate(2026, 3, 1).daysUntil(LocalDate(2026, 3, 29)), 28);
      expect(LocalDate(2026, 3, 29).daysUntil(LocalDate(2026, 3, 1)), -28);
    });

    test('knows leap years', () {
      expect(LocalDate.daysInMonth(2028, 2), 29);
      expect(LocalDate.daysInMonth(2026, 2), 28);
      expect(LocalDate.isLeapYear(2000), isTrue);
      expect(LocalDate.isLeapYear(2100), isFalse);
    });
  });

  group('LocalMoment', () {
    // 20:00 in Manila (UTC+8) on 11 December = 12:00 UTC.
    final manila = LocalMoment(
      utc: DateTime.utc(2026, 12, 11, 12),
      offset: const Duration(hours: 8),
    );

    test('shows the time as lived', () {
      expect(manila.wallTime.hour, 20);
      expect(manila.date, LocalDate(2026, 12, 11));
    });

    test('converts to another zone for the "your time" caption', () {
      const yerevan = Duration(hours: 4);
      expect(manila.isInOtherZone(yerevan), isTrue);
      expect(manila.isInOtherZone(const Duration(hours: 8)), isFalse);
      expect(manila.inOffset(yerevan).wallTime.hour, 16);
    });

    test('keeps its day after travelling', () {
      // 02:00 on 12 Dec in Manila is still 11 Dec in Yerevan.
      final late = LocalMoment.fromLocal(
        DateTime(2026, 12, 12, 2),
        const Duration(hours: 8),
      );
      expect(late.date, LocalDate(2026, 12, 12));
      expect(
        late.inOffset(const Duration(hours: 4)).date,
        LocalDate(2026, 12, 11),
      );
    });

    test('now uses the clock and its offset', () {
      final clock = FakeClock(
        nowUtc: DateTime.utc(2026, 12, 11, 23, 30),
        utcOffset: const Duration(hours: 4),
      );
      final now = LocalMoment.now(clock);
      expect(now.date, LocalDate(2026, 12, 12));
      expect(now.offsetMinutes, 240);
    });

    test('round-trips through storage', () {
      final stored = LocalMoment.fromStorage(
        manila.utcMillis,
        manila.offsetMinutes,
      );
      expect(stored, manila);
    });
  });

  group('PartialDate', () {
    test('allows any part to be missing, but a day needs a month', () {
      expect(PartialDate.validate(year: 2019).isRight(), isTrue);
      expect(PartialDate.validate(month: 6, year: 2019).isRight(), isTrue);
      expect(PartialDate.validate(day: 14, month: 3).isRight(), isTrue);
      expect(PartialDate.validate(day: 14).isLeft(), isTrue);
      expect(PartialDate.validate(month: 13).isLeft(), isTrue);
      expect(PartialDate.validate(year: 99).isLeft(), isTrue);
    });

    test('29 February only without a year or in a leap year', () {
      expect(PartialDate.validate(day: 29, month: 2).isRight(), isTrue);
      expect(
        PartialDate.validate(day: 29, month: 2, year: 2028).isRight(),
        isTrue,
      );
      expect(
        PartialDate.validate(day: 29, month: 2, year: 2026).isLeft(),
        isTrue,
      );
      expect(PartialDate.validate(day: 31, month: 4).isLeft(), isTrue);
    });

    test('age counts full years', () {
      final birthday = PartialDate(day: 14, month: 3, year: 1990);
      expect(birthday.yearsOn(LocalDate(2026, 3, 13)), 35);
      expect(birthday.yearsOn(LocalDate(2026, 3, 14)), 36);
      expect(
        PartialDate(day: 14, month: 3).yearsOn(LocalDate(2026, 1, 1)),
        isNull,
      );
    });

    test('known for: year alone counts calendar years', () {
      expect(PartialDate(year: 2019).yearsOn(LocalDate(2026, 1, 1)), 7);
      expect(
        PartialDate(month: 6, year: 2019).yearsOn(LocalDate(2026, 5, 1)),
        6,
      );
    });

    test('next birthday, with 29 February on the 28th in other years', () {
      final birthday = PartialDate(day: 14, month: 3);
      expect(
        birthday.nextAnniversary(LocalDate(2026, 3, 14)),
        LocalDate(2026, 3, 14),
      );
      expect(
        birthday.nextAnniversary(LocalDate(2026, 3, 15)),
        LocalDate(2027, 3, 14),
      );
      expect(
        PartialDate(day: 29, month: 2).nextAnniversary(LocalDate(2026, 1, 1)),
        LocalDate(2026, 2, 28),
      );
      expect(
        PartialDate(year: 2019).nextAnniversary(LocalDate(2026, 1, 1)),
        isNull,
      );
    });
  });
}
