import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/utils/date_labels.dart';
import 'package:orbit/presentation/insights/mood/mood_over_time_card.dart';
import 'package:orbit/presentation/insights/mood/mood_pattern_card.dart';
import 'package:orbit/presentation/insights/mood/week_comparison_card.dart';
import 'package:orbit/presentation/insights/utils/insight_texts.dart';
import 'package:orbit/presentation/insights/utils/locked_insight.dart';
import 'package:orbit/presentation/insights/widgets/insight_tab_body.dart';
import 'package:orbit/presentation/insights/widgets/locked_insight_row.dart';
import 'package:orbit/presentation/insights/widgets/tag_averages_card.dart';
import 'package:orbit_core/orbit_core.dart';

/// "How am I": your mood over time, this week against last, by time of day
/// and weekday, and with which tags (Stage 09 answers).
class MoodTab extends StatelessWidget {
  const MoodTab({required this.report, super.key});

  final InsightReport report;

  /// "Mon" … "Sun".
  static const int _shortWeekday = 3;

  @override
  Widget build(BuildContext context) {
    final patterns = report.moodPatterns;
    final comparison = report.moodOverTime.weekComparison;
    return InsightTabBody(
      children: [
        MoodOverTimeCard(
          moodOverTime: report.moodOverTime,
          today: report.today,
        ),
        if (comparison.isLocked)
          LockedInsightRow(locked: LockedInsight.weekComparison(comparison))
        else
          WeekComparisonCard(comparison: comparison.value!),
        // Both patterns need the same days of moods: one row while locked.
        if (patterns.byDayPart.isLocked)
          LockedInsightRow(
            locked: LockedInsight.patterns(
              patterns.byDayPart,
              'Your mood by time of day and weekday',
            ),
          )
        else ...[
          MoodPatternCard<DayPart>(
            title: 'By time of day',
            insight: patterns.byDayPart,
            keys: DayPart.values,
            label: InsightTexts.dayPart,
            phrase: InsightTexts.inDayPart,
          ),
          MoodPatternCard<int>(
            title: 'By weekday',
            insight: patterns.byWeekday,
            keys: const [1, 2, 3, 4, 5, 6, 7],
            label: (day) =>
                DateLabels.weekdays[day - 1].substring(0, _shortWeekday),
            phrase: (day) => 'on ${DateLabels.weekdays[day - 1]}s',
          ),
        ],
        TagAveragesCard(
          title: 'Tags and mood',
          averages: report.moodTags,
          noun: 'mood',
          lockedNeeds:
              'Shows a mood tag once it’s on ${InsightThresholds.tagMin} moods',
          info:
              'For each mood tag you’ve used at least '
              '${InsightThresholds.tagMin} times: your average mood when you '
              'used it, against your usual (the centre line). Right and yellow: '
              'higher than usual. Left and blue: lower. "tired −2.0" means '
              'moods tagged tired were 2 points under your usual. It shows '
              'what went together, not what caused what.',
        ),
      ],
    );
  }
}
