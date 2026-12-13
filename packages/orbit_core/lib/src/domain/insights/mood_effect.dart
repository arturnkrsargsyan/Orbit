import 'package:orbit_core/src/domain/core/value_objects/local_moment.dart';
import 'package:orbit_core/src/domain/interactions/interaction.dart';
import 'package:orbit_core/src/domain/moods/mood_entry.dart';

/// How your mood around interactions compares: the mood just before each
/// one against the mood just after (vault: D014 Insight rules).
///
/// For one interaction:
/// - **before** is the latest mood in the [window] before it;
/// - **after** is its own "mood after", else the earliest mood in the
///   [window] after it;
/// - without both, it gives no data point.
///
/// A group interaction counts fully for each person in it; Stage 08 may
/// refine that.
final class MoodEffect {
  const MoodEffect._({
    required this.count,
    required this.averageBefore,
    required this.averageAfter,
  });

  /// How far from an interaction a mood still says something about it.
  static const Duration window = Duration(hours: 6);

  /// Fewer usable interactions than this, and the effect is hidden: with
  /// one or two it would mostly be chance (Stage 06 answers).
  static const int minCount = 3;

  /// From this many on the effect reads as a finding; below, as an early
  /// sign.
  static const int confidentCount = 5;

  /// Interactions that had a mood both before and after.
  final int count;
  final double averageBefore;
  final double averageAfter;

  /// Positive: your mood tends to be higher after.
  double get change => averageAfter - averageBefore;

  bool get isEnough => count >= minCount;

  bool get isConfident => count >= confidentCount;

  /// Pairs [interactions] with the [moods] around them. [moods] may hold
  /// any moods; only those near an interaction are used.
  static MoodEffect of(
    Iterable<Interaction> interactions,
    Iterable<MoodEntry> moods,
  ) {
    final sorted = [...moods]..sort((a, b) => a.moment.compareTo(b.moment));
    var count = 0;
    var before = 0;
    var after = 0;
    for (final interaction in interactions) {
      final moodBefore = _before(interaction.moment, sorted);
      final moodAfter = interaction.moodAfter ?? _after(interaction, sorted);
      if (moodBefore == null || moodAfter == null) continue;
      count++;
      before += moodBefore.score.value;
      after += moodAfter.score.value;
    }
    return MoodEffect._(
      count: count,
      averageBefore: count == 0 ? 0 : before / count,
      averageAfter: count == 0 ? 0 : after / count,
    );
  }

  /// The latest mood strictly before [moment], within the window. A mood
  /// logged at the same minute isn't "before".
  static MoodEntry? _before(LocalMoment moment, List<MoodEntry> sorted) {
    final from = moment.utc.subtract(window);
    MoodEntry? found;
    for (final mood in sorted) {
      final at = mood.moment.utc;
      if (!at.isBefore(moment.utc)) break;
      if (!at.isBefore(from)) found = mood;
    }
    return found;
  }

  /// The earliest mood strictly after the interaction, within the window.
  /// Another interaction's own mood after doesn't count: it belongs to
  /// that one.
  static MoodEntry? _after(Interaction interaction, List<MoodEntry> sorted) {
    final start = interaction.moment.utc;
    final end = start.add(window);
    for (final mood in sorted) {
      final at = mood.moment.utc;
      if (at.isAfter(end)) break;
      if (!at.isAfter(start)) continue;
      final linked = mood.interactionId;
      if (linked != null && linked != interaction.id) continue;
      return mood;
    }
    return null;
  }
}
