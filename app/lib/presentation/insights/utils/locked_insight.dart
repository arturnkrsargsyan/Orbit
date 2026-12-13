import 'package:orbit/presentation/insights/utils/insight_texts.dart';
import 'package:orbit_core/orbit_core.dart';

/// An insight not shown yet, with what it still needs: drawn as a slim
/// greyed row in its place (Stage 09 answers).
final class LockedInsight {
  const LockedInsight({
    required this.title,
    required this.needs,
    this.progress,
  });

  /// From an engine result: its count against what it needs.
  LockedInsight.of(
    Insight<Object?> insight, {
    required this.title,
    required this.needs,
  }) : progress = insight.minCount == 0
           ? null
           : (insight.count / insight.minCount).clamp(0, 1).toDouble();

  final String title;

  /// "Needs moods on 14 different days".
  final String needs;

  /// How far along, 0 to 1; null when it can't be counted.
  final double? progress;

  /// The weekly summary, for either span.
  static LockedInsight weeklySummary(Insight<WeeklySummary> insight) =>
      LockedInsight.of(
        insight,
        title: 'Weekly summary',
        needs:
            'Needs ${InsightThresholds.weeklyMinMoods} moods or an '
            'interaction in the week',
      );

  static LockedInsight weekComparison(Insight<WeekComparison> insight) =>
      LockedInsight.of(
        insight,
        title: 'This week against last',
        needs:
            'Needs ${InsightThresholds.weekCompareMin} moods in each of '
            'this week and last',
      );

  static LockedInsight patterns(Insight<Object?> insight, String title) =>
      LockedInsight.of(
        insight,
        title: title,
        needs:
            'Needs moods on ${InsightThresholds.patternMinDays} different '
            'days (${insight.count} so far)',
      );

  static LockedInsight beforeAfter(Insight<MoodEffect> insight, String title) =>
      LockedInsight.of(
        insight,
        title: title,
        needs:
            'Needs ${InsightThresholds.effectMin} interactions with a mood '
            'logged before and after (${insight.count} so far)',
      );

  static LockedInsight followThrough(Insight<FollowThrough> insight) =>
      LockedInsight.of(
        insight,
        title: 'Plans follow-through',
        needs:
            'Needs ${InsightThresholds.planFollowThroughMin} plans marked '
            'done or didn’t happen (${insight.count} so far)',
      );

  /// For a new user: what is nearest to showing, most of the way first.
  static List<LockedInsight> closest(InsightReport report, {int take = 3}) {
    final all = [
      weeklySummary(report.last7Days),
      weekComparison(report.moodOverTime.weekComparison),
      patterns(report.moodPatterns.byDayPart, 'Your mood by time of day'),
      beforeAfter(report.beforeAfter, 'Mood before and after people'),
      followThrough(report.followThrough.overall),
    ]..sort((a, b) => (b.progress ?? 0).compareTo(a.progress ?? 0));
    return all.take(take).toList();
  }

  /// Whether anything at all can be shown yet; until then Overview shows
  /// what's closest instead (Stage 09 answers).
  static bool anyShown(InsightReport report) =>
      !report.lastWeek.isLocked ||
      !report.last7Days.isLocked ||
      !report.moodOverTime.weekComparison.isLocked ||
      !report.moodPatterns.byDayPart.isLocked ||
      !report.beforeAfter.isLocked ||
      !report.followThrough.overall.isLocked ||
      report.people.any((p) => !p.mood.isLocked || !p.rating.isLocked) ||
      report.rhythms.any((r) => !r.rhythm.isLocked) ||
      report.mistakes.isNotEmpty ||
      report.moodTags.isNotEmpty ||
      report.interactionTags.isNotEmpty;

  @override
  String toString() =>
      '$title: $needs${progress == null ? '' : ' (${InsightTexts.percent(progress!)})'}';
}
