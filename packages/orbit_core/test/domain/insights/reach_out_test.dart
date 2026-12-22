import 'package:orbit_core/orbit_core.dart';
import 'package:test/test.dart';

import 'fixtures.dart';

void main() {
  List<ReachOut> reachOut(List<Person> people, List<Interaction> talks) =>
      InsightReport.build(
        InsightData(
          moods: const [],
          interactions: talks,
          people: people,
          plans: const [],
        ),
        now: now,
      ).reachOut;

  /// Met every 10 days, the last time [last] days ago.
  List<Interaction> every10Days(String id, {required int last}) => [
    for (var i = 0; i < 4; i++) talk(daysAgo(last + i * 10), {id}),
  ];

  /// Often until 60 days ago, then once yesterday: less than usual, but
  /// not drifting.
  List<Interaction> lessThanUsual(String id) => [
    for (var day = 63; day < 130; day += 3) talk(daysAgo(day), {id}),
    talk(daysAgo(1), {id}),
  ];

  test('drifting first, then seeing less, then nothing logged', () {
    final result = reachOut(
      [
        person('ani', closeness: 7),
        person('ben', closeness: 9),
        person('cleo', desired: 8),
        person('dan', desired: 9),
        person('eva'),
        person('finn'),
      ],
      [
        ...lessThanUsual('cleo'),
        ...every10Days('eva', last: 30),
        ...every10Days('finn', last: 50),
      ],
    );
    expect(result.map((r) => (r.person.id, r.runtimeType)), [
      ('finn', ReachOutDrifting),
      ('eva', ReachOutDrifting),
      ('cleo', ReachOutSeeingLess),
      ('ben', ReachOutNotLogged),
      ('ani', ReachOutNotLogged),
    ]);
  });

  test('several reasons: shown once, with the first', () {
    final result = reachOut([
      person('ani', closeness: 8, desired: 10),
    ], every10Days('ani', last: 100));
    expect(result.single, isA<ReachOutDrifting>());
  });

  test('a wish already met, or met as often as usual, is no reason', () {
    expect(
      reachOut(
        [person('ani', desired: 5), person('ben', desired: 9)],
        [
          ...lessThanUsual('ani'),
          for (var day = 1; day < 130; day += 3) talk(daysAgo(day), {'ben'}),
        ],
      ),
      isEmpty,
    );
  });

  test('at most five, archived people left out', () {
    final result = reachOut([
      for (var i = 0; i < 7; i++) person('p$i', closeness: 8),
      person('gone', closeness: 10, archived: true),
    ], const []);
    expect(result, hasLength(InsightThresholds.reachOutMax));
    expect(result.map((r) => r.person.id), isNot(contains('gone')));
  });
}
