import 'dart:math';

import 'package:orbit/presentation/core/utils/date_labels.dart';
import 'package:orbit/presentation/insights/utils/weekly_summary_text.dart';
import 'package:orbit_core/orbit_core.dart';

/// One titled block of the Insights preview.
typedef PreviewSection = ({String title, List<String> lines});

/// Every insight as plain lines, for the debug Insights preview (Stage 08
/// answers): numbers and record counts to check against real data, not a
/// design.
abstract final class InsightPreviewLines {
  /// Recent weeks listed under mood over time.
  static const int _weeksShown = 4;

  static List<PreviewSection> of(
    InsightReport report,
    Map<String, Person> people, {
    required int neverLoggedMinCloseness,
  }) {
    String name(String id) => people[id]?.name ?? id;
    String line<T>(String label, Insight<T> insight) => insight.isLocked
        ? '$label · ${strength(insight)}'
        : '$label · ${insight.value} · ${strength(insight)}';
    String date(LocalDate d) => DateLabels.compactDate(d, report.today);

    final mood = report.moodOverTime;
    final patterns = report.moodPatterns;
    final weeks = mood.weeks.entries.toList();
    final follow = report.followThrough;

    String summary(String label, Insight<WeeklySummary> insight) {
      final value = insight.value;
      if (value == null) return '$label · ${strength(insight)}';
      final text = WeeklySummaryText.sentences(value, people).join(' ');
      return '$label (${date(value.span.start)} – ${date(value.span.end)}): '
          '$text';
    }

    return [
      (
        title: 'Weekly summary',
        lines: [
          summary('Last week', report.lastWeek),
          summary('Last 7 days', report.last7Days),
        ],
      ),
      (
        title: 'Mood over time',
        lines: [
          line('This week vs last', mood.weekComparison),
          for (final week in weeks.skip(max(0, weeks.length - _weeksShown)))
            'Week of ${date(week.key)} · ${week.value}',
        ],
      ),
      (
        title: 'Mood patterns',
        lines: [
          _buckets('Time of day', patterns.byDayPart, (p) => p.name),
          _buckets(
            'Weekday',
            patterns.byWeekday,
            (d) => DateLabels.weekdays[d - 1].substring(0, 3),
          ),
        ],
      ),
      (
        title: 'Before and after',
        lines: [
          line('Everyone', report.beforeAfter),
          for (final entry in report.beforeAfterByType.entries)
            line(entry.key.name, entry.value),
        ],
      ),
      (
        title: 'People and mood',
        lines: [
          for (final p in report.people) ...[
            '${name(p.personId)} · ${p.lift?.name ?? '–'} · '
                '${line('mood', p.mood)} · ${line('rating', p.rating)}',
            if (p.moodSplit case final split?) '   mood $split',
            if (p.ratingSplit case final split?) '   rating $split',
          ],
        ],
      ),
      (
        title: 'Rhythm and drift',
        lines: [
          for (final r in report.rhythms) line(name(r.personId), r.rhythm),
          'Drifting: ${report.drifting.map((r) => name(r.personId)).join(', ')}',
        ],
      ),
      (
        title: 'Frequency',
        lines: [
          'Most seen: ${report.mostSeen.map(name).join(', ')}',
          for (final f in report.frequencies) '${name(f.personId)} · $f',
        ],
      ),
      (
        title: 'Recurring mistakes',
        lines: [for (final m in report.mistakes) '$m'],
      ),
      (
        title: 'Tags and mood',
        lines: [
          for (final t in report.moodTags) 'mood · $t',
          for (final t in report.interactionTags) 'rating · $t',
        ],
      ),
      (
        title: 'Plans follow-through',
        lines: [
          line('Everyone', follow.overall),
          for (final entry in follow.perPerson.entries)
            line(name(entry.key), entry.value),
        ],
      ),
      (
        title: 'Wish vs reality',
        lines: [for (final w in report.closerWishes) '$w'],
      ),
      (
        title: 'Never logged (closeness $neverLoggedMinCloseness+)',
        lines: [
          for (final p in report.neverLogged)
            '${p.name} · closeness ${p.closeness.value}',
        ],
      ),
    ];
  }

  /// "locked: 2 of 3, 1 more to go", "early sign, based on 4".
  static String strength<T>(Insight<T> insight) => switch (insight.strength) {
    InsightStrength.locked =>
      'locked: ${insight.count} of ${insight.minCount}, '
          '${insight.remaining} more to go',
    InsightStrength.earlySign => 'early sign, based on ${insight.count}',
    InsightStrength.finding => 'based on ${insight.count}',
  };

  static String _buckets<K>(
    String label,
    Insight<MoodBuckets<K>> insight,
    String Function(K) key,
  ) {
    final value = insight.value;
    if (value == null) return '$label · ${strength(insight)}';
    final best = value.best;
    final worst = value.worst;
    return '$label · '
        '${value.buckets.entries.map((e) => '${key(e.key)} ${e.value}').join(', ')}'
        '${best == null ? '' : ' · best ${key(best)}'}'
        '${worst == null ? '' : ', worst ${key(worst)}'}'
        ' · ${strength(insight)}';
  }
}
