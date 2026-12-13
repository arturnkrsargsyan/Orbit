import 'package:orbit_core/orbit_core.dart';
import 'package:test/test.dart';

void main() {
  test('four shapes, each with its span', () {
    expect(PlanWhen.someday.kind, PlanWhenKind.someday);
    expect(PlanWhen.someday.start, isNull);

    final year = PlanWhen.inYear(2027);
    expect(year.kind, PlanWhenKind.year);
    expect(
      (year.start, year.end),
      (LocalDate(2027, 1, 1), LocalDate(2027, 12, 31)),
    );

    final february = PlanWhen.inMonth(2028, 2);
    expect(february.kind, PlanWhenKind.month);
    expect(february.end, LocalDate(2028, 2, 29), reason: 'leap year');

    final day = PlanWhen.onDay(LocalDate(2027, 3, 14));
    expect(day.kind, PlanWhenKind.day);
    expect(day.date, LocalDate(2027, 3, 14));
    expect(day.start, day.end);
    expect(february.date, isNull);
  });

  test('a month needs a year; a day needs a month and must exist', () {
    expect(PlanWhen.validate(month: 3).isLeft(), isTrue);
    expect(PlanWhen.validate(year: 2027, day: 3).isLeft(), isTrue);
    expect(PlanWhen.validate(year: 2027, month: 2, day: 29).isLeft(), isTrue);
    expect(PlanWhen.validate(year: 2027, month: 2, day: 28).isRight(), isTrue);
  });

  test('has passed once its last day is behind', () {
    final march = PlanWhen.inMonth(2027, 3);
    expect(march.hasPassed(LocalDate(2027, 3, 31)), isFalse);
    expect(march.hasPassed(LocalDate(2027, 4, 1)), isTrue);
    expect(PlanWhen.someday.hasPassed(LocalDate(2099, 1, 1)), isFalse);
  });
}
