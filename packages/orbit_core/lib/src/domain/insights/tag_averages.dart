import 'package:orbit_core/src/domain/insights/insight_thresholds.dart';
import 'package:orbit_core/src/domain/interactions/interaction.dart';
import 'package:orbit_core/src/domain/moods/mood_entry.dart';
import 'package:orbit_core/src/domain/tags/tag.dart';

/// The average with one tag against the average overall: "tired" days
/// average 4.2, against 6.1 overall.
final class TagAverage {
  const TagAverage({
    required this.tag,
    required this.average,
    required this.count,
    required this.overall,
  });

  final Tag tag;
  final double average;

  /// Times the tag was used (on rated interactions, for ratings).
  final int count;

  /// The average of everything, for comparison.
  final double overall;

  /// Positive: better with this tag.
  double get difference => average - overall;

  @override
  String toString() =>
      '${tag.label}: ${average.toStringAsFixed(1)} ($count) vs '
      '${overall.toStringAsFixed(1)}';
}

/// Mood with each mood tag, and the rating with each interaction tag.
/// Tags used fewer than 5 times are left out; highest first.
abstract final class TagAverages {
  static List<TagAverage> ofMoods(List<MoodEntry> moods) =>
      _of([for (final mood in moods) (mood.score.value, mood.tags)]);

  static List<TagAverage> ofInteractions(List<Interaction> interactions) =>
      _of([
        for (final interaction in interactions)
          if (interaction.rating case final rating?)
            (rating.value, interaction.interactionTags),
      ]);

  static List<TagAverage> _of(List<(int, List<Tag>)> scored) {
    if (scored.isEmpty) return const [];
    final overall =
        scored.fold(0, (sum, item) => sum + item.$1) / scored.length;
    final sums = <String, int>{};
    final counts = <String, int>{};
    final tags = <String, Tag>{};
    for (final (score, itemTags) in scored) {
      for (final tag in itemTags) {
        tags[tag.id] = tag;
        sums[tag.id] = (sums[tag.id] ?? 0) + score;
        counts[tag.id] = (counts[tag.id] ?? 0) + 1;
      }
    }
    return [
      for (final id in tags.keys)
        if (counts[id]! >= InsightThresholds.tagMin)
          TagAverage(
            tag: tags[id]!,
            average: sums[id]! / counts[id]!,
            count: counts[id]!,
            overall: overall,
          ),
    ]..sort((a, b) => b.average.compareTo(a.average));
  }
}
