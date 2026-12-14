import 'package:orbit_core/src/domain/insights/insight.dart';
import 'package:orbit_core/src/domain/insights/insight_thresholds.dart';
import 'package:orbit_core/src/domain/insights/mood_effect.dart';
import 'package:orbit_core/src/domain/interactions/interaction.dart';
import 'package:orbit_core/src/domain/moods/mood_entry.dart';

/// Whether time with someone tends to leave you better or worse.
enum Lift { lifts, drains, steady }

/// The same result just the two of you and in a group.
final class Split<T> {
  const Split({required this.oneOnOne, required this.group});

  final T oneOnOne;
  final T group;

  @override
  String toString() => 'just you two: $oneOnOne · in a group: $group';
}

/// How interactions were rated, on average.
final class RatingSummary {
  const RatingSummary({
    required this.average,
    required this.count,
    required this.groupCount,
  });

  factory RatingSummary.of(Iterable<Interaction> interactions) {
    var sum = 0;
    var count = 0;
    var groupCount = 0;
    for (final interaction in interactions) {
      final rating = interaction.rating;
      if (rating == null) continue;
      sum += rating.value;
      count++;
      if (interaction.participantIds.length > 1) groupCount++;
    }
    return RatingSummary(
      average: count == 0 ? 0 : sum / count,
      count: count,
      groupCount: groupCount,
    );
  }

  final double average;

  /// Rated interactions.
  final int count;

  /// How many of [count] were in a group.
  final int groupCount;

  @override
  String toString() =>
      '${average.toStringAsFixed(1)} ($count, $groupCount in a group)';
}

/// How time with one person goes: your mood before and after, and the
/// ratings. Group interactions count fully, with how many there were; with
/// enough of both kinds, also split (Stage 08 answers).
final class PersonEffect {
  PersonEffect._({
    required this.personId,
    required this.mood,
    required this.moodSplit,
    required this.rating,
    required this.ratingSplit,
  });

  /// [interactions] are this person's; [moods] may be anyone's.
  factory PersonEffect.of(
    String personId,
    List<Interaction> interactions,
    List<MoodEntry> moods,
  ) {
    // Sorted once for the effect and both halves of its split.
    final sorted = MoodEffect.sortByMoment(moods);
    final effect = MoodEffect.ofSorted(interactions, sorted);
    final rating = RatingSummary.of(interactions);
    final oneOnOne = [
      for (final i in interactions)
        if (i.participantIds.length == 1) i,
    ];
    final group = [
      for (final i in interactions)
        if (i.participantIds.length > 1) i,
    ];

    Split<T>? split<T>(T Function(List<Interaction>) of, int Function(T) n) {
      final alone = of(oneOnOne);
      final together = of(group);
      return n(alone) >= InsightThresholds.splitMin &&
              n(together) >= InsightThresholds.splitMin
          ? Split(oneOnOne: alone, group: together)
          : null;
    }

    return PersonEffect._(
      personId: personId,
      mood: Insight.of(
        count: effect.count,
        minCount: InsightThresholds.effectMin,
        confidentCount: InsightThresholds.effectConfident,
        compute: () => effect,
      ),
      moodSplit: split(
        (list) => MoodEffect.ofSorted(list, sorted),
        (e) => e.count,
      ),
      rating: Insight.of(
        count: rating.count,
        minCount: InsightThresholds.ratingMin,
        compute: () => rating,
      ),
      ratingSplit: split(RatingSummary.of, (r) => r.count),
    );
  }

  final String personId;
  final Insight<MoodEffect> mood;
  final Split<MoodEffect>? moodSplit;
  final Insight<RatingSummary> rating;
  final Split<RatingSummary>? ratingSplit;

  /// Null while the mood effect is locked.
  Lift? get lift => liftOf(mood.value);

  /// What [effect] says about lift; null without one, or with too few
  /// interactions to tell ([MoodEffect.isEnough]).
  static Lift? liftOf(MoodEffect? effect) {
    if (effect == null || !effect.isEnough) return null;
    final change = effect.change;
    if (change >= InsightThresholds.liftDifference) return Lift.lifts;
    if (change <= -InsightThresholds.liftDifference) return Lift.drains;
    return Lift.steady;
  }
}
