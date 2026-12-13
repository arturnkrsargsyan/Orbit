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
/// tooltip that a tap pins to the nearest dot until you tap it again or
/// another (owner, 9e: not only while pressed). Used for mood over time
/// and a person's ratings.
///
/// Stateful only for the pinned dot.
class ScoreLineChart extends StatefulWidget {
  const ScoreLineChart({
    required this.line,
    required this.minX,
    required this.maxX,
    required this.startLabel,
    required this.endLabel,
    required this.semanticsLabel,
    super.key,
  });

  /// Joined by the line, oldest first.
  final List<ScorePoint> line;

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
  State<ScoreLineChart> createState() => _ScoreLineChartState();
}

class _ScoreLineChartState extends State<ScoreLineChart> {
  /// The pinned point's index on the line.
  int? _pin;

  @override
  void didUpdateWidget(ScoreLineChart old) {
    super.didUpdateWidget(old);
    // Another range: the pinned dot is gone.
    if (old.minX != widget.minX || old.maxX != widget.maxX) _pin = null;
  }

  /// A tap pins the nearest dot with a tooltip, or unpins it when it's the
  /// pinned one or nothing is near.
  void _onTouch(FlTouchEvent event, LineTouchResponse? response) {
    if (event is! FlTapUpEvent) return;
    final pin = response?.lineBarSpots?.firstOrNull?.spotIndex;
    setState(() => _pin = pin == _pin ? null : pin);
  }

  @override
  Widget build(BuildContext context) {
    final line = widget.line;
    final minX = widget.minX;
    final maxX = widget.maxX;
    final pin = switch (_pin) {
      final p? when p < line.length => p,
      _ => null,
    };
    final colors = context.colors;
    final span = maxX - minX;
    final edge = span <= 0 ? 1.0 : span * ScoreLineChart._edgeShare;
    final labelStyle = context.text.labelSmall?.copyWith(
      color: colors.textSecondary,
    );
    final bar = LineChartBarData(
      spots: [for (final p in line) FlSpot(p.x, p.value)],
      showingIndicators: [?pin],
      isCurved: true,
      // A smooth line that never bends past its points (above 10).
      preventCurveOverShooting: true,
      color: colors.textPrimary.withValues(alpha: ScoreLineChart._lineOpacity),
      barWidth: OrbitChartStyle.lineWidth,
      isStrokeCapRound: true,
      dotData: FlDotData(
        getDotPainter: (spot, _, _, _) => OrbitChartStyle.dot(colors, spot.y),
      ),
      belowBarData: BarAreaData(
        show: true,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            colors.accent.withValues(alpha: ScoreLineChart._fillOpacity),
            colors.accent.withValues(alpha: 0),
          ],
        ),
      ),
    );

    return Semantics(
      label: widget.semanticsLabel,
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
                lineBarsData: [bar],
                showingTooltipIndicators: [
                  if (pin != null)
                    ShowingTooltipIndicators([
                      LineBarSpot(bar, 0, bar.spots[pin]),
                    ]),
                ],
                gridData: const FlGridData(show: false),
                borderData: FlBorderData(show: false),
                extraLinesData: OrbitChartStyle.guides(colors),
                titlesData: OrbitChartStyle.scoreTitles(context),
                lineTouchData: LineTouchData(
                  // Taps pin a tooltip (above), so the built-in one that
                  // shows only while pressed would double it.
                  handleBuiltInTouches: false,
                  touchCallback: _onTouch,
                  getTouchedSpotIndicator: (_, indexes) => [
                    for (final _ in indexes)
                      TouchedSpotIndicatorData(
                        FlLine(color: colors.border, strokeWidth: 1),
                        FlDotData(
                          getDotPainter: (spot, _, _, _) => OrbitChartStyle.dot(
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
                        LineTooltipItem(
                          line[spot.spotIndex].tooltip,
                          OrbitChartStyle.tooltipText(context) ??
                              const TextStyle(),
                        ),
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
                Text(widget.startLabel, style: labelStyle),
                Text(widget.endLabel, style: labelStyle),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
