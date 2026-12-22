import 'package:orbit_core/src/domain/core/value_objects/local_moment.dart';
import 'package:orbit_core/src/domain/insights/insight_thresholds.dart';
import 'package:orbit_core/src/domain/interactions/interaction.dart';
import 'package:orbit_core/src/domain/moods/mood_entry.dart';

/// How your mood around interactions compares: the mood just before each
/// one against the mood just after (vault: D014 Insight rules).
///
/// For one interaction:
/// - **before** is the latest mood in the [window] before it, else your
///   usual mood in the month before it (vault: D052); [usualCount] says how
///   many used that;
/// - **after** is its own "mood after", else the earliest mood in the
///   [window] after it;
/// - without both, it gives no data point.
///
/// A group interaction counts fully for each person in it, and
/// [groupCount] says how many of the [count] were in a group (Stage 08
/// answers).
final class MoodEffect {
  const MoodEffect._({
    required this.count,
    required this.groupCount,
    required this.usualCount,
    required this.averageBefore,
    required this.averageAfter,
  });

  /// See [InsightThresholds.moodWindow].
  static const Duration window = InsightThresholds.moodWindow;

  /// Fewer usable interactions than this, and the effect is hidden.
  static const int minCount = InsightThresholds.effectMin;

  /// From this many on the effect reads as a finding; below, as an early
  /// sign.
  static const int confidentCount = InsightThresholds.effectConfident;

  /// Interactions with a mood after, and a mood before or a usual mood to
  /// compare it with.
  final int count;

  /// How many of [count] had more than one person in them.
  final int groupCount;

  /// How many of [count] had no mood just before them and were compared
  /// with your usual mood instead.
  final int usualCount;
  final double averageBefore;
  final double averageAfter;

  /// Positive: your mood tends to be higher after.
  double get change => averageAfter - averageBefore;

  bool get isEnough => count >= minCount;

  bool get isConfident => count >= confidentCount;

  @override
  String toString() =>
      'MoodEffect(${averageBefore.toStringAsFixed(1)} → '
      '${averageAfter.toStringAsFixed(1)}, $count, $groupCount in a group, '
      '$usualCount from usual)';

  /// Pairs [interactions] with the [moods] around them. [moods] may hold
  /// any moods; only those near an interaction are used.
  static MoodEffect of(
    Iterable<Interaction> interactions,
    Iterable<MoodEntry> moods,
  ) => ofSorted(interactions, sortByMoment(moods));

  /// [moods] oldest first, as [ofSorted] takes them.
  static List<MoodEntry> sortByMoment(Iterable<MoodEntry> moods) =>
      [...moods]..sort((a, b) => a.moment.compareTo(b.moment));

  /// [of] for moods already sorted by [sortByMoment]: working out many
  /// effects from the same moods (one per person on the map) sorts them
  /// once instead of every time.
  static MoodEffect ofSorted(
    Iterable<Interaction> interactions,
    List<MoodEntry> sorted,
  ) {
    var count = 0;
    var groupCount = 0;
    var usualCount = 0;
    var before = 0.0;
    var after = 0;
    for (final interaction in interactions) {
      final moodAfter = interaction.moodAfter ?? _after(interaction, sorted);
      if (moodAfter == null) continue;
      final moodBefore = _before(interaction.moment, sorted);
      final compared =
          moodBefore?.score.value.toDouble() ??
          _usual(interaction.moment, sorted);
      if (compared == null) continue;
      count++;
      if (interaction.participantIds.length > 1) groupCount++;
      if (moodBefore == null) usualCount++;
      before += compared;
      after += moodAfter.score.value;
    }
    return MoodEffect._(
      count: count,
      groupCount: groupCount,
      usualCount: usualCount,
      averageBefore: count == 0 ? 0 : before / count,
      averageAfter: count == 0 ? 0 : after / count,
    );
  }

  /// The latest mood strictly before [moment], within the window. A mood
  /// logged at the same minute isn't "before".
  static MoodEntry? _before(LocalMoment moment, List<MoodEntry> sorted) {
    MoodEntry? found;
    for (
      var i = _firstFrom(sorted, moment.utc.subtract(window));
      i < sorted.length;
      i++
    ) {
      if (!sorted[i].moment.utc.isBefore(moment.utc)) break;
      found = sorted[i];
    }
    return found;
  }

  /// Your average mood in the days before [moment], or null with too few
  /// moods to call it usual. Only looks back: moods that came later can't
  /// have been your usual then.
  static double? _usual(LocalMoment moment, List<MoodEntry> sorted) {
    const days = Duration(days: InsightThresholds.usualMoodDays);
    var count = 0;
    var sum = 0;
    for (
      var i = _firstFrom(sorted, moment.utc.subtract(days));
      i < sorted.length;
      i++
    ) {
      if (!sorted[i].moment.utc.isBefore(moment.utc)) break;
      count++;
      sum += sorted[i].score.value;
    }
    return count < InsightThresholds.usualMoodMin ? null : sum / count;
  }

  /// The earliest mood strictly after the interaction, within the window.
  /// Another interaction's own mood after doesn't count: it belongs to
  /// that one.
  static MoodEntry? _after(Interaction interaction, List<MoodEntry> sorted) {
    final start = interaction.moment.utc;
    final end = start.add(window);
    for (var i = _firstFrom(sorted, start); i < sorted.length; i++) {
      final mood = sorted[i];
      final at = mood.moment.utc;
      if (at.isAfter(end)) break;
      if (!at.isAfter(start)) continue;
      final linked = mood.interactionId;
      if (linked != null && linked != interaction.id) continue;
      return mood;
    }
    return null;
  }

  /// The first mood at or after [from]: found by halving, so a year of
  /// moods isn't walked from the start for every interaction.
  static int _firstFrom(List<MoodEntry> sorted, DateTime from) {
    var low = 0;
    var high = sorted.length;
    while (low < high) {
      final middle = (low + high) >> 1;
      if (sorted[middle].moment.utc.isBefore(from)) {
        low = middle + 1;
      } else {
        high = middle;
      }
    }
    return low;
  }
}
