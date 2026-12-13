import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/core/utils/date_labels.dart';
import 'package:orbit/presentation/insights/utils/insight_texts.dart';
import 'package:orbit_core/orbit_core.dart';

/// One dot per day of [span] in the colour of that day's average mood; an
/// empty ring for a day without moods.
class WeekDots extends StatelessWidget {
  const WeekDots({required this.span, required this.days, super.key});

  final DateSpan span;
  final Map<LocalDate, MoodAverage> days;

  /// Big enough to tell colours apart at a glance.
  static const double _dotSize = 22;
  static const double _ringWidth = 1.5;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final labelStyle = context.text.labelSmall?.copyWith(
      color: colors.textSecondary,
    );
    return Row(
      children: [
        for (var i = 0; i < span.days; i++)
          Expanded(
            child: Builder(
              builder: (context) {
                final day = span.start.addDays(i);
                final mood = days[day];
                final weekday = DateLabels.weekdays[day.weekday - 1];
                return Semantics(
                  label: mood == null
                      ? '$weekday: no mood'
                      : '$weekday: mood ${InsightTexts.number(mood.average)}',
                  excludeSemantics: true,
                  child: Column(
                    children: [
                      Text(weekday.substring(0, 1), style: labelStyle),
                      const SizedBox(height: OrbitSpacing.xs),
                      Container(
                        width: _dotSize,
                        height: _dotSize,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: mood == null
                              ? null
                              : colors.mood(
                                  mood.average.round().clamp(
                                    Score.min,
                                    Score.max,
                                  ),
                                ),
                          border: mood == null
                              ? Border.all(
                                  color: colors.border,
                                  width: _ringWidth,
                                )
                              : null,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}
