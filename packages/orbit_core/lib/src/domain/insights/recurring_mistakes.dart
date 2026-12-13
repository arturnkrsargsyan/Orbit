import 'package:orbit_core/src/domain/core/value_objects/local_date.dart';
import 'package:orbit_core/src/domain/insights/insight_thresholds.dart';
import 'package:orbit_core/src/domain/interactions/interaction.dart';
import 'package:orbit_core/src/domain/tags/tag.dart';

/// Whether a mistake comes up less or more than before.
enum MistakeTrend { rarer, steady, moreOften }

/// One mistake tag over the last 90 days (Stage 08 answers).
final class MistakeStat {
  const MistakeStat({
    required this.tag,
    required this.count,
    required this.recentCount,
    required this.lastNoted,
    required this.weeksSinceLast,
    required this.againThisWeek,
    required this.trend,
    this.weekly = const [],
  });

  final Tag tag;

  /// Times noted in each of the last [InsightThresholds.mistakeStripWeeks]
  /// weeks (7-day spans ending today), oldest first.
  final List<int> weekly;

  /// Times noted in the last 90 days.
  final int count;

  /// Times noted in the last 30 days.
  final int recentCount;
  final LocalDate lastNoted;

  /// Whole weeks since it was last noted: "3 weeks without".
  final int weeksSinceLast;

  /// Noted twice within 7 days, the latest in the last 7 days.
  final bool againThisWeek;

  /// Null with too few notes to say.
  final MistakeTrend? trend;

  /// Twice in 30 days is already a pattern.
  bool get isRecurring =>
      recentCount >= InsightThresholds.mistakeRecurringCount;

  @override
  String toString() =>
      '${tag.label}: $count in 90 days, $recentCount in 30'
      '${isRecurring ? ', recurring' : ''}'
      '${againThisWeek ? ', again this week' : ''}'
      ', $weeksSinceLast weeks since${trend == null ? '' : ', $trend'}';
}

/// Mistakes you noted, most frequent first.
abstract final class RecurringMistakes {
  static List<MistakeStat> of(
    List<Interaction> interactions, {
    required LocalDate today,
  }) {
    final rankStart = today.addDays(1 - InsightThresholds.mistakeRankDays);
    final dates = <String, List<LocalDate>>{};
    final tags = <String, Tag>{};
    for (final interaction in interactions) {
      final date = interaction.moment.date;
      if (date.isBefore(rankStart) || date.isAfter(today)) continue;
      for (final tag in interaction.mistakeTags) {
        tags[tag.id] = tag;
        (dates[tag.id] ??= []).add(date);
      }
    }

    final recentStart = today.addDays(
      1 - InsightThresholds.mistakeRecurringDays,
    );
    final stats = [
      for (final entry in dates.entries)
        _stat(tags[entry.key]!, entry.value..sort(), today, recentStart),
    ];
    return stats..sort((a, b) {
      final byCount = b.count.compareTo(a.count);
      return byCount != 0 ? byCount : b.lastNoted.compareTo(a.lastNoted);
    });
  }

  static MistakeStat _stat(
    Tag tag,
    List<LocalDate> dates,
    LocalDate today,
    LocalDate recentStart,
  ) {
    const againDays = InsightThresholds.mistakeAgainDays;
    final last = dates.last;
    final recent = dates.where((d) => !d.isBefore(recentStart)).length;
    final again =
        dates.length >= 2 &&
        dates[dates.length - 2].daysUntil(last) < againDays &&
        last.daysUntil(today) < againDays;

    MistakeTrend? trend;
    if (dates.length >= InsightThresholds.mistakeTrendMin) {
      // The last 30 days against the 60 before, per 30 days.
      final earlier = (dates.length - recent) / 2;
      trend = recent < earlier
          ? MistakeTrend.rarer
          : recent > earlier
          ? MistakeTrend.moreOften
          : MistakeTrend.steady;
    }
    return MistakeStat(
      tag: tag,
      count: dates.length,
      recentCount: recent,
      lastNoted: last,
      weeksSinceLast: last.daysUntil(today) ~/ DateTime.daysPerWeek,
      againThisWeek: again,
      trend: trend,
      weekly: [
        for (
          var week = InsightThresholds.mistakeStripWeeks - 1;
          week >= 0;
          week--
        )
          dates.where((d) {
            final ago = d.daysUntil(today);
            return ago >= week * DateTime.daysPerWeek &&
                ago < (week + 1) * DateTime.daysPerWeek;
          }).length,
      ],
    );
  }
}
