import 'package:orbit_core/orbit_core.dart';
import 'package:test/test.dart';

import 'fixtures.dart';

void main() {
  test('one report from one snapshot; archived people left out', () {
    final lifts = [
      for (var d = 1; d <= 3; d++)
        moodTalk(daysAgo(d * 10), {'ani'}, before: 5, after: 8),
    ];
    final drains = [
      for (var d = 1; d <= 3; d++)
        moodTalk(
          daysAgo(d * 10 + 1),
          {'ben'},
          before: 7,
          after: 5,
          type: InteractionType.call,
        ),
    ];
    final data = InsightData(
      moods: [
        for (final p in [...lifts, ...drains]) ...p.$2,
      ],
      interactions: [
        for (final p in [...lifts, ...drains]) p.$1,
        talk(daysAgo(5), {'gone'}),
      ],
      people: [
        person('ani', closeness: 6, desired: 9),
        person('ben'),
        person('cleo', closeness: 8),
        person('dan', closeness: 6),
        person('gone', closeness: 9, archived: true),
      ],
      plans: const [],
    );

    final report = InsightReport.build(data, now: now);

    expect(report.beforeAfter.count, 6);
    expect(report.beforeAfterByType[InteractionType.call]!.value!.change, -2);
    expect(report.beforeAfterByType[InteractionType.message]!.isLocked, isTrue);
    expect(report.people.map((p) => (p.personId, p.lift)), [
      ('ani', Lift.lifts),
      ('ben', Lift.drains),
    ]);
    expect(report.reachOut.map((r) => r.person.id), ['cleo']);
    expect(report.mostSeen, ['ani', 'ben']);
    expect(report.rhythms, isNotEmpty);
  });

  test('nothing logged: everything locked or empty, nothing breaks', () {
    final report = InsightReport.build(InsightData.empty, now: now);
    expect(report.beforeAfter.isLocked, isTrue);
    expect(report.lastWeek.isLocked, isTrue);
    expect(report.people, isEmpty);
    expect(report.mostSeen, isEmpty);
  });
}
