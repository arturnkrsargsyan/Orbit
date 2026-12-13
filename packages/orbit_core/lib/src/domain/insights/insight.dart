/// How sure an insight is.
enum InsightStrength {
  /// Not enough records yet; hidden, with how many more it needs.
  locked,

  /// Enough to show, too few to be sure: "Early sign".
  earlySign,

  /// Enough to say it plainly.
  finding,
}

/// One result with what's behind it: every insight says how many records
/// it's based on (vault: D014 Insight rules) and how many more it needs
/// (Stage 09 shows insights appearing as data grows).
final class Insight<T> {
  const Insight._({
    required this.value,
    required this.count,
    required this.minCount,
    required this.confidentCount,
  });

  /// Works out the value only once [count] reaches [minCount]; below that
  /// there's nothing honest to show. Without [confidentCount], shown means
  /// a finding.
  factory Insight.of({
    required int count,
    required int minCount,
    required T Function() compute,
    int? confidentCount,
  }) => Insight._(
    value: count >= minCount ? compute() : null,
    count: count,
    minCount: minCount,
    confidentCount: confidentCount ?? minCount,
  );

  /// For a rule that isn't one count (a weekly summary needs some moods
  /// *or* an interaction): shown when [enough], always as a finding.
  /// [minCount] is what [remaining] counts towards.
  factory Insight.when({
    required bool enough,
    required int count,
    required int minCount,
    required T Function() compute,
  }) => Insight._(
    value: enough ? compute() : null,
    count: count,
    minCount: minCount,
    confidentCount: 0,
  );

  /// Null while locked.
  final T? value;

  /// The records it's based on.
  final int count;
  final int minCount;
  final int confidentCount;

  InsightStrength get strength => value == null
      ? InsightStrength.locked
      : count < confidentCount
      ? InsightStrength.earlySign
      : InsightStrength.finding;

  bool get isLocked => strength == InsightStrength.locked;

  /// Records still needed to unlock it; 0 once shown.
  int get remaining => value != null
      ? 0
      : count >= minCount
      ? 1
      : minCount - count;

  @override
  String toString() => 'Insight($strength, $count records, $value)';
}
