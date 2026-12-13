import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/insights/utils/insight_colors.dart';
import 'package:orbit/presentation/insights/utils/insight_texts.dart';
import 'package:orbit/presentation/insights/visuals/segment_bar.dart';
import 'package:orbit_core/orbit_core.dart';

/// One row of [ScoreCompareBars].
typedef ScoreRow = ({String label, double value});

/// Values on the 1–10 scale as bars one under the other, each with its
/// label and number and in its mood colour: last week and this, before and
/// after. Close values never overlap, and a small difference still shows
/// (owner, 9e: replaces two dots on one line).
class ScoreCompareBars extends StatelessWidget {
  const ScoreCompareBars({required this.rows, super.key});

  final List<ScoreRow> rows;

  /// Room for "Last week" and "Before".
  static const double _labelWidth = 76;

  /// Room for "10.0".
  static const double _valueWidth = 36;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      children: [
        for (final (i, row) in rows.indexed) ...[
          if (i > 0) const SizedBox(height: OrbitSpacing.xs),
          Row(
            children: [
              SizedBox(
                width: _labelWidth,
                child: Text(
                  row.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.bodyMedium?.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ),
              Expanded(
                child: SegmentBar(
                  segments: [
                    (
                      share: row.value / Score.max,
                      color: InsightColors.score(colors, row.value),
                    ),
                  ],
                ),
              ),
              SizedBox(
                width: _valueWidth,
                child: Text(
                  InsightTexts.number(row.value),
                  textAlign: TextAlign.end,
                  style: context.text.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
