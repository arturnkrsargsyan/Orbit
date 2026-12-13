import 'package:orbit_core/orbit_core.dart';
import 'package:test/test.dart';

import 'fixtures.dart';

void main() {
  final interrupted = tag('interrupted', TagKind.mistake);
  final defensive = tag('got defensive', TagKind.mistake);
  final deepTalk = tag('deep talk', TagKind.interaction);

  Interaction noted(int days, List<Tag> tags) =>
      talk(daysAgo(days), {'ben'}, tags: tags);

  test('twice in 30 days is recurring; twice in a week, again', () {
    final stats = RecurringMistakes.of([
      noted(2, [interrupted, deepTalk]),
      noted(5, [interrupted]),
      noted(20, [defensive]),
      noted(200, [defensive]),
    ], today: today);

    expect(stats.map((s) => s.tag.label), ['interrupted', 'got defensive']);
    final first = stats.first;
    expect(first.count, 2);
    expect(first.isRecurring, isTrue);
    expect(first.againThisWeek, isTrue);
    expect(first.weeksSinceLast, 0);
    // Days 2 and 5 ago: both in the latest week of the strip.
    expect(first.weekly, hasLength(12));
    expect(first.weekly.last, 2);
    expect(first.weekly.reduce((a, b) => a + b), 2);
    // Too few notes to tell a trend.
    expect(first.trend, isNull);

    final second = stats.last;
    expect(second.count, 1, reason: 'the one 200 days ago is too old');
    expect(second.isRecurring, isFalse);
    expect(second.weeksSinceLast, 2);
  });

  test('twice, but a week apart or long ago, isn’t "again"', () {
    expect(
      RecurringMistakes.of([
        noted(1, [interrupted]),
        noted(8, [interrupted]),
      ], today: today).single.againThisWeek,
      isFalse,
    );
    expect(
      RecurringMistakes.of([
        noted(10, [interrupted]),
        noted(12, [interrupted]),
      ], today: today).single.againThisWeek,
      isFalse,
    );
  });

  test('rarer, steady or more often: the last 30 days against before', () {
    MistakeTrend? trend(List<int> days) => RecurringMistakes.of([
      for (final d in days) noted(d, [interrupted]),
    ], today: today).single.trend;

    expect(trend([5, 40, 50, 60, 70]), MistakeTrend.rarer);
    expect(trend([5, 10, 15, 40]), MistakeTrend.moreOften);
    expect(trend([5, 40, 70]), MistakeTrend.steady);
  });
}
