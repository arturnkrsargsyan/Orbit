/// How far back sample data reaches.
enum SampleSpan {
  month(30),
  threeMonths(90),
  year(365);

  const SampleSpan(this.days);

  final int days;
}

/// Moods every day, or on random days only (some days left empty, like a
/// real person who forgets).
enum SampleMoodDays { daily, random }

/// What "Add sample data" makes (Settings, debug only; vault: D018).
final class SampleOptions {
  const SampleOptions({
    this.span = SampleSpan.threeMonths,
    this.moodDays = SampleMoodDays.daily,
    this.minMoodsADay = 2,
    this.maxMoodsADay = 4,
    this.people = 10,
    this.interactionsAWeek = 3,
  }) : assert(
         minMoodsADay >= 1 && minMoodsADay <= maxMoodsADay,
         'At least one mood a day, min not above max',
       );

  final SampleSpan span;
  final SampleMoodDays moodDays;

  /// Moods on a day that has any, picked between the two.
  final int minMoodsADay;
  final int maxMoodsADay;
  final int people;
  final int interactionsAWeek;

  /// The sheet's limits.
  static const int mostMoodsADay = 10;
  static const int fewestPeople = 2;

  /// The map is built for up to 200 people (vault: D037), so sample data
  /// goes that far to try it.
  static const int mostPeople = 200;
  static const int mostInteractionsAWeek = 20;

  SampleOptions copyWith({
    SampleSpan? span,
    SampleMoodDays? moodDays,
    int? minMoodsADay,
    int? maxMoodsADay,
    int? people,
    int? interactionsAWeek,
  }) => SampleOptions(
    span: span ?? this.span,
    moodDays: moodDays ?? this.moodDays,
    minMoodsADay: minMoodsADay ?? this.minMoodsADay,
    maxMoodsADay: maxMoodsADay ?? this.maxMoodsADay,
    people: people ?? this.people,
    interactionsAWeek: interactionsAWeek ?? this.interactionsAWeek,
  );
}
