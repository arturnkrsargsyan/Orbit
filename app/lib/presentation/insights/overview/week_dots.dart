import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/core/utils/date_labels.dart';
import 'package:orbit/presentation/insights/utils/insight_colors.dart';
import 'package:orbit/presentation/insights/utils/insight_texts.dart';
import 'package:orbit_core/orbit_core.dart';

/// A dot per day of [span] in the colour of that day's average mood, with
/// the number inside: neighbouring colours are hard to tell apart (9e).
/// Tap one for its exact average. An empty ring for a day without moods.
class WeekDots extends StatelessWidget {
  const WeekDots({required this.span, required this.days, super.key});

  final DateSpan span;
  final Map<LocalDate, MoodAverage> days;

  /// Room for a number inside.
  static const double _dotSize = 30;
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
                final fill = mood == null
                    ? null
                    : InsightColors.score(colors, mood.average);
                final message = mood == null
                    ? '$weekday · no mood'
                    : '$weekday · ${InsightTexts.number(mood.average)} · '
                          '${InsightTexts.count(mood.count, 'mood')}';
                return Tooltip(
                  message: message,
                  triggerMode: TooltipTriggerMode.tap,
                  excludeFromSemantics: true,
                  child: Semantics(
                    label: message,
                    child: Column(
                      children: [
                        Text(weekday.substring(0, 1), style: labelStyle),
                        const SizedBox(height: OrbitSpacing.xs),
                        Container(
                          width: _dotSize,
                          height: _dotSize,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: fill,
                            border: fill == null
                                ? Border.all(
                                    color: colors.border,
                                    width: _ringWidth,
                                  )
                                : null,
                          ),
                          child: fill == null
                              ? null
                              : Text(
                                  '${mood!.average.round()}',
                                  style: context.text.labelMedium?.copyWith(
                                    color: ColorContrast.textOn(fill),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}
