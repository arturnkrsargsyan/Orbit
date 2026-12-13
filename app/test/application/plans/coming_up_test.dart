import 'package:flutter_test/flutter_test.dart';
import 'package:orbit/application/plans/coming_up.dart';
import 'package:orbit_core/orbit_core.dart';

void main() {
  // 12 December 2026.
  final today = LocalDate(2026, 12, 12);
  final created = DateTime.utc(2026);

  Plan plan(
    String title,
    PlanWhen when, {
    Set<String> people = const {'ani'},
  }) => Plan(
    id: title,
    title: title,
    when: when,
    status: PlanStatus.open,
    personIds: people,
    createdAt: created,
  );

  Person person(String id, {int? day, int? month, bool archived = false}) =>
      Person(
        id: id,
        name: id,
        closeness: Score(5),
        createdAt: created,
        birthday: day == null
            ? PartialDate.empty
            : PartialDate(day: day, month: month),
        archivedAt: archived ? created : null,
      );

  List<String> titles(Iterable<ComingUpItem> items) => [
    for (final item in items)
      switch (item) {
        PlanComingUp(:final plan) => plan.title,
        BirthdayComingUp(:final person) => 'birthday:${person.id}',
      },
  ];

  test('soon is 30 days for days, the month itself, a year’s December', () {
    final comingUp = ComingUp(
      today: today,
      people: const {},
      openPlans: [
        plan('in 30 days', PlanWhen.onDay(today.addDays(30))),
        plan('in 31 days', PlanWhen.onDay(today.addDays(31))),
        plan('this month', PlanWhen.inMonth(2026, 12)),
        plan('next month', PlanWhen.inMonth(2027, 1)),
        plan('this year', PlanWhen.inYear(2026)),
        plan('next year', PlanWhen.inYear(2027)),
        plan('someday', PlanWhen.someday),
        plan('tomorrow', PlanWhen.onDay(today.addDays(1))),
      ],
    );

    // By the day each is due: a month and a year are due at their end.
    expect(titles(comingUp.soon), [
      'tomorrow',
      'this month',
      'this year',
      'in 30 days',
    ]);
    // Later too, by when each is due; someday last.
    expect(comingUp.later.map((p) => p.title), [
      'in 31 days',
      'next month',
      'next year',
      'someday',
    ]);
    expect(comingUp.stillOpen, isEmpty);
  });

  test('a passed plan is still open, oldest first, and leads on Today', () {
    final comingUp = ComingUp(
      today: today,
      people: const {},
      openPlans: [
        plan('yesterday', PlanWhen.onDay(today.addDays(-1))),
        plan('november', PlanWhen.inMonth(2026, 11)),
        plan('last year', PlanWhen.inYear(2025)),
        plan('today', PlanWhen.onDay(today)),
      ],
    );

    expect(comingUp.stillOpen.map((p) => p.title), [
      'last year',
      'november',
      'yesterday',
    ]);
    expect(titles(comingUp.forToday), [
      'last year',
      'november',
      'yesterday',
      'today',
    ]);
  });

  test('birthdays within 30 days, unless archived or already planned', () {
    final comingUp = ComingUp(
      today: today,
      people: {
        'ani': person('ani', day: 14, month: 12),
        'ben': person('ben', day: 2, month: 1),
        'cleo': person('cleo', day: 20, month: 12, archived: true),
        'dan': person('dan', day: 20, month: 1),
        'eve': person('eve', day: 16, month: 12),
      },
      openPlans: [
        plan(
          'surprise',
          PlanWhen.onDay(LocalDate(2026, 12, 16)),
          people: {'eve'},
        ),
      ],
    );

    expect(titles(comingUp.soon), ['birthday:ani', 'surprise', 'birthday:ben']);
  });
}
