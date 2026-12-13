import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/core/ui/charts/orbit_chart_style.dart';

/// One point of a [ScoreLineChart]: a 1–10 value at [x], and what its
/// tooltip says.
final class ScorePoint {
  const ScorePoint(this.x, this.value, this.tooltip);

  final double x;
  final double value;
  final String tooltip;
}

/// 1–10 values over time: a calm line, dots in their mood colour, and a
/// tooltip on touch. Used for mood over time and a person's ratings.
class ScoreLineChart extends StatelessWidget {
  const ScoreLineChart({
    required this.line,
    required this.minX,
    required this.maxX,
    required this.startLabel,
    required this.endLabel,
    required this.semanticsLabel,
    this.dots = const [],
    this.lineDots = true,
    super.key,
  });

  /// Joined by the line, oldest first.
  final List<ScorePoint> line;

  /// Dots without a line (each rating, under its running average).
  final List<ScorePoint> dots;

  /// Whether [line]'s points get dots and tooltips of their own.
  final bool lineDots;

  /// The span left to right.
  final double minX;
  final double maxX;

  /// Under the chart's two ends: "3 Sep", "Today".
  final String startLabel;
  final String endLabel;

  /// What the chart says, for screen readers.
  final String semanticsLabel;

  /// Kept clear at each side, as a share of the span, so end dots show
  /// whole.
  static const double _edgeShare = 0.03;

  /// The line stays quieter than its dots: the mood colours lead.
  static const double _lineOpacity = 0.55;

  /// A soft wash under the line, fading to nothing: shape, not a colour.
  static const double _fillOpacity = 0.14;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final span = maxX - minX;
    final edge = span <= 0 ? 1.0 : span * _edgeShare;
    final labelStyle = context.text.labelSmall?.copyWith(
      color: colors.textSecondary,
    );
    // Bar 0 is the line, bar 1 the loose dots.
    final bars = [
      LineChartBarData(
        spots: [for (final p in line) FlSpot(p.x, p.value)],
        isCurved: true,
        // A smooth line that never bends past its points (above 10).
        preventCurveOverShooting: true,
        color: lineDots
            ? colors.textPrimary.withValues(alpha: _lineOpacity)
            : colors.textSecondary,
        barWidth: OrbitChartStyle.lineWidth,
        isStrokeCapRound: true,
        dotData: FlDotData(
          show: lineDots,
          getDotPainter: (spot, _, _, _) => OrbitChartStyle.dot(colors, spot.y),
        ),
        belowBarData: BarAreaData(
          show: lineDots,
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              colors.accent.withValues(alpha: _fillOpacity),
              colors.accent.withValues(alpha: 0),
            ],
          ),
        ),
      ),
      LineChartBarData(
        spots: [for (final p in dots) FlSpot(p.x, p.value)],
        color: Colors.transparent,
        barWidth: 0,
        dotData: FlDotData(
          getDotPainter: (spot, _, _, _) => OrbitChartStyle.dot(colors, spot.y),
        ),
      ),
    ];
    String? tooltipFor(LineBarSpot spot) => switch (spot.barIndex) {
      0 when lineDots => line[spot.spotIndex].tooltip,
      1 => dots[spot.spotIndex].tooltip,
      _ => null,
    };

    return Semantics(
      label: semanticsLabel,
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: OrbitChartStyle.height,
            child: LineChart(
              duration: OrbitChartStyle.animation,
              LineChartData(
                minX: minX - edge,
                maxX: maxX + edge,
                minY: OrbitChartStyle.minScore,
                maxY: OrbitChartStyle.maxScore,
                lineBarsData: bars,
                gridData: const FlGridData(show: false),
                borderData: FlBorderData(show: false),
                extraLinesData: OrbitChartStyle.guides(colors),
                titlesData: OrbitChartStyle.scoreTitles(context),
                lineTouchData: LineTouchData(
                  getTouchedSpotIndicator: (bar, indexes) => [
                    for (final _ in indexes)
                      // The line under loose dots isn't a value of its own.
                      bar == bars[0] && !lineDots
                          ? null
                          : TouchedSpotIndicatorData(
                              FlLine(color: colors.border, strokeWidth: 1),
                              FlDotData(
                                getDotPainter: (spot, _, _, _) =>
                                    OrbitChartStyle.dot(
                                      colors,
                                      spot.y,
                                      radius: OrbitChartStyle.touchedDotRadius,
                                    ),
                              ),
                            ),
                  ],
                  touchTooltipData: LineTouchTooltipData(
                    getTooltipColor: (_) => colors.surface,
                    tooltipBorder: OrbitChartStyle.tooltipBorder(colors),
                    tooltipBorderRadius: OrbitRadii.smAll,
                    tooltipPadding: OrbitChartStyle.tooltipPadding,
                    fitInsideHorizontally: true,
                    fitInsideVertically: true,
                    getTooltipItems: (spots) => [
                      for (final spot in spots)
                        if (tooltipFor(spot) case final text?)
                          LineTooltipItem(
                            text,
                            OrbitChartStyle.tooltipText(context) ??
                                const TextStyle(),
                          )
                        else
                          null,
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: OrbitSpacing.xs),
          Padding(
            padding: const EdgeInsets.only(
              left: OrbitChartStyle.scoreAxisWidth,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(startLabel, style: labelStyle),
                Text(endLabel, style: labelStyle),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
