import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit_core/orbit_core.dart';

/// The look every chart shares, from the theme: quiet guides, the mood
/// colours for values, a calm tooltip (vault: Design system).
abstract final class OrbitChartStyle {
  /// Tall enough to tell 6 from 7, short enough to stay a summary.
  static const double height = 160;

  /// Room left of the plot for "10".
  static const double scoreAxisWidth = 24;

  /// Half a step above 10 and below 1, so dots at the ends show whole.
  static const double minScore = Score.min - 0.5;
  static const double maxScore = Score.max + 0.5;

  /// Guide lines and their labels: evenly spaced across the scale.
  static const List<int> scoreGuides = [1, 4, 7, 10];

  static const double dotRadius = 4;

  /// A touched dot grows a little, so it's clear which one the tooltip is
  /// about.
  static const double touchedDotRadius = 6;

  static const double lineWidth = 2.5;

  /// Fast enough not to wait for, slow enough to see what changed.
  static const Duration animation = Duration(milliseconds: 300);

  /// A value's mood colour: its rounded score's.
  static Color scoreColor(OrbitColors colors, double value) =>
      colors.mood(value.round().clamp(Score.min, Score.max));

  static FlDotCirclePainter dot(
    OrbitColors colors,
    double value, {
    double radius = dotRadius,
  }) => FlDotCirclePainter(
    radius: radius,
    color: scoreColor(colors, value),
    strokeWidth: 0,
  );

  /// Faint lines at [scoreGuides].
  static ExtraLinesData guides(OrbitColors colors) => ExtraLinesData(
    horizontalLines: [
      for (final value in scoreGuides)
        HorizontalLine(
          y: value.toDouble(),
          color: colors.border,
          strokeWidth: 1,
        ),
    ],
  );

  /// A chart's labels share a fixed width, so they grow with the phone's
  /// text size only this far: more and a week's seven names would run into
  /// each other on a 320 phone. The same numbers are in the text around.
  static const double _maxLabelScale = 1.3;

  /// For the labels on a chart's axes.
  static TextScaler labelScaler(BuildContext context) =>
      MediaQuery.textScalerOf(context).clamp(maxScaleFactor: _maxLabelScale);

  /// "1, 4, 7, 10" on the left; nothing on the other sides.
  static FlTitlesData scoreTitles(BuildContext context) {
    final style = context.text.labelSmall?.copyWith(
      color: context.colors.textSecondary,
    );
    final scaler = labelScaler(context);
    return FlTitlesData(
      topTitles: const AxisTitles(),
      rightTitles: const AxisTitles(),
      bottomTitles: const AxisTitles(),
      leftTitles: AxisTitles(
        sideTitles: SideTitles(
          showTitles: true,
          reservedSize: scoreAxisWidth,
          interval: 1,
          getTitlesWidget: (value, meta) =>
              scoreGuides.contains(value) && value == value.roundToDouble()
              ? Text('${value.toInt()}', style: style, textScaler: scaler)
              : const SizedBox.shrink(),
        ),
      ),
    );
  }

  static TextStyle? tooltipText(BuildContext context) =>
      context.text.labelMedium?.copyWith(color: context.colors.textPrimary);

  static BorderSide tooltipBorder(OrbitColors colors) =>
      BorderSide(color: colors.border);

  static const EdgeInsets tooltipPadding = EdgeInsets.symmetric(
    horizontal: OrbitSpacing.sm,
    vertical: OrbitSpacing.xs,
  );
}
