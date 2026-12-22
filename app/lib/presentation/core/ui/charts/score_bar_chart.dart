import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/core/ui/charts/orbit_chart_style.dart';
import 'package:orbit_core/orbit_core.dart';

/// One bar of a [ScoreBarChart]: a label and the average under it; null
/// when there were too few to say.
final class ScoreBar {
  const ScoreBar(this.label, this.value, this.tooltip);

  final String label;
  final double? value;
  final String tooltip;
}

/// Averages side by side on the 1–10 scale, each bar in its mood colour
/// over a faint full-height track, the value under its label.
class ScoreBarChart extends StatelessWidget {
  const ScoreBarChart({
    required this.bars,
    required this.semanticsLabel,
    super.key,
  });

  final List<ScoreBar> bars;
  final String semanticsLabel;

  /// Wide bars for a few, narrower for a week's seven.
  static const double _wideBar = 28;
  static const double _narrowBar = 16;
  static const int _wideUpTo = 4;

  static const double _labelsGap = OrbitSpacing.xs;

  /// Two lines under each bar, its label (labelSmall, 16 high) and its
  /// value (labelMedium, 18 high), before the phone's text size.
  static const double _labelsHeight = 16 + 18;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final width = bars.length <= _wideUpTo ? _wideBar : _narrowBar;
    final labelStyle = context.text.labelSmall?.copyWith(
      color: colors.textSecondary,
    );
    final valueStyle = context.text.labelMedium;
    final scaler = OrbitChartStyle.labelScaler(context);

    return Semantics(
      label: semanticsLabel,
      excludeSemantics: true,
      child: SizedBox(
        height: OrbitChartStyle.height,
        child: BarChart(
          duration: OrbitChartStyle.animation,
          BarChartData(
            minY: 0,
            maxY: Score.max.toDouble(),
            alignment: BarChartAlignment.spaceAround,
            gridData: const FlGridData(show: false),
            borderData: FlBorderData(show: false),
            barGroups: [
              for (final (i, bar) in bars.indexed)
                BarChartGroupData(
                  x: i,
                  barRods: [
                    BarChartRodData(
                      toY: bar.value ?? 0,
                      width: width,
                      color: bar.value == null
                          ? Colors.transparent
                          : OrbitChartStyle.scoreColor(colors, bar.value!),
                      borderRadius: OrbitRadii.smAll,
                      backDrawRodData: BackgroundBarChartRodData(
                        show: true,
                        toY: Score.max.toDouble(),
                        color: colors.surfaceMuted,
                      ),
                    ),
                  ],
                ),
            ],
            titlesData: FlTitlesData(
              topTitles: const AxisTitles(),
              rightTitles: const AxisTitles(),
              leftTitles: const AxisTitles(),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: _labelsGap + scaler.scale(_labelsHeight),
                  getTitlesWidget: (value, meta) {
                    final bar = bars[value.toInt()];
                    final number = bar.value;
                    return SideTitleWidget(
                      meta: meta,
                      space: _labelsGap,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            bar.label,
                            style: labelStyle,
                            textScaler: scaler,
                          ),
                          Text(
                            number == null ? '–' : number.toStringAsFixed(1),
                            style: valueStyle,
                            textScaler: scaler,
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
            barTouchData: BarTouchData(
              touchTooltipData: BarTouchTooltipData(
                getTooltipColor: (_) => colors.surface,
                tooltipBorder: OrbitChartStyle.tooltipBorder(colors),
                tooltipBorderRadius: OrbitRadii.smAll,
                tooltipPadding: OrbitChartStyle.tooltipPadding,
                fitInsideHorizontally: true,
                fitInsideVertically: true,
                getTooltipItem: (group, _, _, _) {
                  final bar = bars[group.x];
                  return bar.value == null
                      ? null
                      : BarTooltipItem(
                          bar.tooltip,
                          OrbitChartStyle.tooltipText(context) ??
                              const TextStyle(),
                        );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
