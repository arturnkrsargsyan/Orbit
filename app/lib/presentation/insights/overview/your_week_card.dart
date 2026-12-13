import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/ui/widgets/sliding_segments.dart';
import 'package:orbit/presentation/core/utils/date_labels.dart';
import 'package:orbit/presentation/insights/overview/week_dots.dart';
import 'package:orbit/presentation/insights/overview/week_highlights.dart';
import 'package:orbit/presentation/insights/utils/insight_texts.dart';
import 'package:orbit/presentation/insights/utils/locked_insight.dart';
import 'package:orbit/presentation/insights/widgets/change_chip.dart';
import 'package:orbit/presentation/insights/widgets/insight_card.dart';
import 'package:orbit/presentation/insights/widgets/kpi_tile.dart';
import 'package:orbit/presentation/insights/widgets/locked_insight_row.dart';
import 'package:orbit_core/orbit_core.dart';

enum _WeekSpan { lastWeek, last7Days }

/// The week at a glance: four numbers with their change from the week
/// before, a dot per day, and its highlights; last week (Monday to Sunday)
/// or the last 7 days (Stage 08 answers, 9e).
///
/// Stateful only for the switch, which belongs to this visit.
class YourWeekCard extends StatefulWidget {
  const YourWeekCard({required this.report, required this.people, super.key});

  final InsightReport report;
  final Map<String, Person> people;

  @override
  State<YourWeekCard> createState() => _YourWeekCardState();
}

class _YourWeekCardState extends State<YourWeekCard> {
  /// The rolling week first: it always includes today.
  _WeekSpan _span = _WeekSpan.last7Days;

  @override
  Widget build(BuildContext context) {
    final report = widget.report;
    final today = report.today;
    final (insight, span) = switch (_span) {
      _WeekSpan.lastWeek => (report.lastWeek, DateSpan.lastWeek(today)),
      _WeekSpan.last7Days => (report.last7Days, DateSpan.last7Days(today)),
    };
    final summary = insight.value;

    return InsightCard(
      title: 'Your week',
      meta:
          '${DateLabels.compactDate(span.start, today)} – '
          '${DateLabels.compactDate(span.end, today)}',
      basis: summary == null
          ? null
          : '${InsightTexts.basis(summary.mood?.count ?? 0, noun: 'mood')} '
                'and ${InsightTexts.count(summary.interactionCount, 'interaction')}',
      children: [
        SlidingSegments<_WeekSpan>(
          segments: const [
            SlidingSegment(value: _WeekSpan.lastWeek, label: 'Last week'),
            SlidingSegment(value: _WeekSpan.last7Days, label: 'Last 7 days'),
          ],
          selected: _span,
          onChanged: (span) => setState(() => _span = span),
        ),
        if (summary == null) ...[
          WeekDots(span: span, days: report.moodOverTime.days),
          LockedInsightRow(locked: LockedInsight.weeklySummary(insight)),
        ] else ...[
          KpiGrid(tiles: _tiles(summary)),
          WeekDots(span: span, days: report.moodOverTime.days),
          WeekHighlights(summary: summary, people: widget.people),
        ],
      ],
    );
  }

  static List<Widget> _tiles(WeeklySummary summary) {
    final mood = summary.mood;
    final before = summary.previousMood;
    return [
      KpiTile(
        label: 'Mood',
        value: mood == null ? '–' : InsightTexts.number(mood.average),
        chip: mood == null || before == null
            ? null
            : ChangeChip(change: mood.average - before.average),
      ),
      KpiTile(
        label: 'Interactions',
        value: '${summary.interactionCount}',
        chip: ChangeChip(
          change: (summary.interactionCount - summary.previousInteractionCount)
              .toDouble(),
          decimals: 0,
        ),
      ),
      KpiTile(
        label: 'People seen',
        value: '${summary.peopleSeen.length}',
        chip: ChangeChip(
          change: (summary.peopleSeen.length - summary.previousPeopleSeen)
              .toDouble(),
          decimals: 0,
        ),
      ),
      KpiTile(label: 'Plans done', value: '${summary.plansDone}'),
    ];
  }
}
