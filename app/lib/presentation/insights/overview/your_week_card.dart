import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/ui/widgets/sliding_segments.dart';
import 'package:orbit/presentation/core/utils/date_labels.dart';
import 'package:orbit/presentation/insights/overview/week_dots.dart';
import 'package:orbit/presentation/insights/utils/insight_texts.dart';
import 'package:orbit/presentation/insights/utils/locked_insight.dart';
import 'package:orbit/presentation/insights/utils/weekly_summary_text.dart';
import 'package:orbit/presentation/insights/widgets/insight_card.dart';
import 'package:orbit/presentation/insights/widgets/locked_insight_row.dart';
import 'package:orbit_core/orbit_core.dart';

enum _WeekSpan { lastWeek, last7Days }

/// The weekly summary in sentences, with a switch between last week
/// (Monday to Sunday) and the last 7 days (Stage 08 answers), and a dot
/// per day in its mood colour.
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
  /// The rolling week first: it always includes today, so it changes as you
  /// log.
  _WeekSpan _span = _WeekSpan.last7Days;

  @override
  Widget build(BuildContext context) {
    final report = widget.report;
    final insight = switch (_span) {
      _WeekSpan.lastWeek => report.lastWeek,
      _WeekSpan.last7Days => report.last7Days,
    };
    final summary = insight.value;
    final span = switch (_span) {
      _WeekSpan.lastWeek => DateSpan.lastWeek(report.today),
      _WeekSpan.last7Days => DateSpan.last7Days(report.today),
    };
    final today = report.today;

    return InsightCard(
      title: 'Your week',
      subtitle:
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
        WeekDots(span: span, days: report.moodOverTime.days),
        if (summary == null)
          LockedInsightRow(locked: LockedInsight.weeklySummary(insight))
        else
          for (final sentence in WeeklySummaryText.sentences(
            summary,
            widget.people,
          ))
            Text(sentence, style: context.text.bodyMedium),
      ],
    );
  }
}
