import 'package:flutter_test/flutter_test.dart';
import 'package:orbit/presentation/insights/utils/weekly_summary_text.dart';
import 'package:orbit_core/orbit_core.dart';

void main() {
  final today = LocalDate(2026, 12, 12);
  LocalMoment at(int daysAgo) => LocalMoment.fromLocal(
    DateTime(2026, 12, 12 - daysAgo, 12),
    Duration.zero,
  );
  Person person(String id) => Person(
    id: id,
    name: id[0].toUpperCase() + id.substring(1),
    closeness: Score(5),
    createdAt: DateTime.utc(2026),
  );
  const interrupted = Tag(
    id: 'interrupted',
    kind: TagKind.mistake,
    label: 'interrupted',
  );

  test('a week in sentences', () {
    final data = InsightData(
      moods: [
        MoodEntry(id: 'm1', moment: at(1), score: Score(8)), // Friday
        MoodEntry(id: 'm2', moment: at(2), score: Score(4)), // Thursday
        MoodEntry(id: 'm3', moment: at(10), score: Score(3)),
      ],
      interactions: [
        Interaction(
          id: 'i1',
          moment: at(1),
          type: InteractionType.inPerson,
          participantIds: const {'ani', 'ben'},
          rating: Score(9),
        ),
        Interaction(
          id: 'i2',
          moment: at(3),
          type: InteractionType.call,
          participantIds: const {'ani'},
          tags: const [interrupted],
        ),
      ],
      people: [person('ani'), person('ben')],
      plans: const [],
    );
    final summary = WeeklySummary.of(
      data,
      DateSpan.last7Days(today),
      offset: Duration.zero,
    ).value!;

    expect(WeeklySummaryText.sentences(summary, data.people), [
      'Your mood averaged 6.0 over 2 moods, up from 3.0.',
      'Friday was your best day; Thursday the hardest.',
      'You logged 2 interactions with 2 people.',
      'You saw Ani most.',
      'The best one went 9 of 10, with Ani and Ben.',
      'You noted 1 mistake, most often “interrupted”.',
    ]);
  });
}
