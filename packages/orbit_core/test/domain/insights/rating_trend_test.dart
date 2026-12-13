import 'package:orbit_core/orbit_core.dart';
import 'package:test/test.dart';

void main() {
  // Midday 12 December 2026.
  final now = LocalMoment.fromLocal(DateTime(2026, 12, 12, 12), Duration.zero);

  Interaction rated(int daysAgo, int? rating) => Interaction(
    id: 'i$daysAgo',
    moment: LocalMoment.fromLocal(
      DateTime(2026, 12, 12 - daysAgo, 10),
      Duration.zero,
    ),
    type: InteractionType.call,
    participantIds: const {'ani'},
    rating: rating == null ? null : Score(rating),
  );

  test('ranges count rated interactions only, within their days', () {
    final trend = RatingTrend([
      rated(1, 8),
      rated(2, null),
      rated(5, 6),
      rated(20, 4),
      rated(200, 2),
    ], now: now);
    expect(trend.ratedCount, 4);
    expect(trend.ratedIn(TrendRange.week), hasLength(2));
    expect(trend.ratedIn(TrendRange.month), hasLength(3));
    expect(trend.ratedIn(TrendRange.all), hasLength(4));
    expect(trend.canShow(TrendRange.week), isTrue);
  });

  test('starts on the shortest range with 3 ratings, else all time', () {
    expect(
      RatingTrend([
        rated(1, 8),
        rated(3, 6),
        rated(20, 4),
      ], now: now).defaultRange,
      TrendRange.month,
    );
    expect(
      RatingTrend([
        rated(1, 8),
        rated(3, 6),
        rated(5, 4),
      ], now: now).defaultRange,
      TrendRange.week,
    );
    final sparse = RatingTrend([rated(1, 8), rated(300, 6)], now: now);
    expect(sparse.defaultRange, TrendRange.all);
    expect(sparse.canShow(TrendRange.week), isFalse, reason: 'one rating');
  });

  test('averages compare with the same length of time before', () {
    final trend = RatingTrend([
      rated(1, 8),
      rated(3, 6),
      rated(9, 4),
      rated(12, 2),
    ], now: now);
    expect(trend.average(TrendRange.week), 7);
    expect(trend.previousAverage(TrendRange.week), 3);
    expect(trend.previousAverage(TrendRange.all), isNull);
  });

  test('points average each day, week or month, like mood over time', () {
    final trend = RatingTrend([
      rated(1, 9),
      rated(1, 7),
      rated(3, 6),
      rated(40, 4),
    ], now: now);
    // A month in days: 11 Dec has two ratings.
    expect(
      [
        for (final (date, value) in trend.pointsIn(TrendRange.month))
          (date, value.average, value.count),
      ],
      [(LocalDate(2026, 12, 9), 6.0, 1), (LocalDate(2026, 12, 11), 8.0, 2)],
    );
    // A year in months: November and December.
    expect(
      [for (final (date, _) in trend.pointsIn(TrendRange.year)) date],
      [LocalDate(2026, 11, 1), LocalDate(2026, 12, 1)],
    );
  });
}
