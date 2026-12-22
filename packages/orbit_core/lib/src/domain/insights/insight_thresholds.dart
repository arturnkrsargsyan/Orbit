/// Every limit the insights use, in one place, so they can be tuned
/// together (vault: D014 Insight rules, Stage 08 answers). Below a
/// minimum an insight stays locked; it would mostly be chance.
abstract final class InsightThresholds {
  /// How far from an interaction a mood still says something about it.
  static const Duration moodWindow = Duration(hours: 6);

  /// With no mood just before an interaction, it is compared with your
  /// usual mood: the average of this many days before it (vault: D052).
  /// A month follows how you've been lately without hanging on one week.
  static const int usualMoodDays = 30;

  /// Moods in those days before there is a "usual"; fewer would mostly be
  /// chance.
  static const int usualMoodMin = 10;

  /// Interactions with a mood before and after, to show an effect (as an
  /// early sign) and to call it a finding (Stage 06 answers).
  static const int effectMin = 3;
  static const int effectConfident = 5;

  /// One-on-one and group interactions each need this many before a
  /// person's results are also shown split (Stage 08 answers).
  static const int splitMin = 3;

  /// Points of mood change before someone "lifts" or "drains" you; less
  /// is "steady". Half a point on a 1–10 scale is noticeable, not noise.
  static const double liftDifference = 0.5;

  /// Rated interactions before a person's average rating is shown.
  static const int ratingMin = 3;

  /// Days with moods before time-of-day and weekday patterns show: two
  /// weeks covers every weekday twice.
  static const int patternMinDays = 14;

  /// Moods in a time slot or weekday before it's part of a pattern.
  static const int patternBucketMin = 3;

  /// Moods in each of two weeks before they're compared.
  static const int weekCompareMin = 3;

  /// Interactions with someone before their rhythm is known: four give
  /// three gaps, enough for a middle value.
  static const int rhythmMinInteractions = 4;

  /// Drifting: the current gap is at least this many times the usual one…
  static const double driftFactor = 2;

  /// …and at least this many days, so a weekly friend isn't "drifting"
  /// after a fortnight's break.
  static const int driftMinDays = 14;

  /// Days of history before a person's usual frequency is worked out.
  static const int frequencyMinHistoryDays = 60;

  /// How far back frequency looks for the usual rate.
  static const int frequencyHistoryDays = 180;

  /// "This month" for frequency: the last 30 days.
  static const int frequencyRecentDays = 30;

  /// A mistake is recurring when noted this many times within
  /// [mistakeRecurringDays] (Stage 08 answers: twice is already a
  /// pattern).
  static const int mistakeRecurringCount = 2;
  static const int mistakeRecurringDays = 30;

  /// Twice within this many days, the latest in it: "again this week".
  static const int mistakeAgainDays = 7;

  /// The weekly strip under each mistake: 12 weeks fit inside the 90-day
  /// ranking, and show a season at a glance.
  static const int mistakeStripWeeks = 12;

  /// The ranking of mistakes looks this far back.
  static const int mistakeRankDays = 90;

  /// Notes of a mistake (in the ranking window) before "getting rarer" is
  /// judged.
  static const int mistakeTrendMin = 3;

  /// Uses of a tag before its average mood or rating is shown.
  static const int tagMin = 5;

  /// Ended plans before follow-through is shown, so one
  /// cancelled plan isn't a verdict.
  static const int planFollowThroughMin = 3;

  /// A week (or 7 days) needs this many moods, or [weeklyMinInteractions]
  /// interactions, for a summary.
  static const int weeklyMinMoods = 3;
  static const int weeklyMinInteractions = 1;

  /// Closeness from which someone counts as close: worth a word when
  /// nothing is logged with them (vault: D057).
  static const int closeFrom = 7;

  /// For someone you'd like to be closer to: the last this-many days
  /// against your usual.
  static const int wishRecentDays = 60;

  /// People on the Reach out card: few enough to actually do.
  static const int reachOutMax = 5;
}
