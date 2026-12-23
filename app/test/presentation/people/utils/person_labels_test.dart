import 'package:flutter_test/flutter_test.dart';
import 'package:orbit/presentation/people/utils/person_labels.dart';
import 'package:orbit_core/orbit_core.dart';

void main() {
  final today = LocalDate(2026, 6, 15);
  String label({int? day, int? month, int? year}) => PersonLabels.birthday(
    PartialDate(day: day, month: month, year: year),
    today,
  );

  test('a birthday with its day shows the age', () {
    expect(label(day: 14, month: 3), '14 March');
    expect(label(day: 14, month: 3, year: 1990), '14 March · 36 years old');
    expect(
      label(day: 18, month: 6, year: 1990),
      '18 June · turns 36 in 3 days',
    );
  });

  test('a birthday without its day claims no more than is known', () {
    expect(label(month: 3), 'March');
    expect(label(year: 1990), '1990 · turns 36 this year');
    expect(label(month: 3, year: 1990), 'March 1990 · 36 years old');
    expect(label(month: 9, year: 1990), 'September 1990 · 35 years old');
    expect(label(month: 6, year: 1990), 'June 1990 · turns 36 this month');
    expect(label(year: 2026), '2026');
  });

  test('only a full day can be soon', () {
    int? days(PartialDate birthday) =>
        PersonLabels.daysToBirthday(birthday, today);
    expect(days(PartialDate(day: 18, month: 6)), 3);
    expect(days(PartialDate(month: 6)), isNull);
    expect(days(PartialDate(year: 1990)), isNull);
  });
}
