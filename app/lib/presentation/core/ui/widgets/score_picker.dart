import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/core/ui/widgets/score_slot.dart';
import 'package:orbit_core/orbit_core.dart';

/// Which colours the circles use.
enum ScorePalette {
  /// The mood scale, violet to orange: mood and interaction ratings.
  mood,

  /// One accent colour, light to strong: closeness. The mood scale stays
  /// reserved for how things feel, so a low closeness never looks "bad".
  accent,
}

/// A 1–10 scale as numbered circles: mood, rating, closeness.
///
/// Always one row, so it reads as a scale from low to high on any screen
/// (vault: D052). The numbers are narrow on a phone, so the whole slot
/// around each is its tap area, with no gaps between them.
class ScorePicker extends StatelessWidget {
  const ScorePicker({
    required this.onPicked,
    this.selected,
    this.palette = ScorePalette.mood,
    this.name = 'Mood',
    this.lowLabel = 'Low',
    this.highLabel = 'Great',
    this.showEnds = true,
    super.key,
  });

  final ValueChanged<Score> onPicked;

  /// The picked score; the others are dimmed while one is picked.
  final Score? selected;
  final ScorePalette palette;

  /// What the scale measures, read by screen readers: "Mood 7 of 10".
  final String name;

  /// Words under the two ends of the scale.
  final String lowLabel;
  final String highLabel;
  final bool showEnds;

  /// Keeps the numbers together on a wide page: ten slots of 48, the tap
  /// size Material asks for.
  static const double _maxWidth = 480;

  @override
  Widget build(BuildContext context) {
    final endStyle = context.text.labelSmall?.copyWith(
      color: context.colors.textSecondary,
    );
    return Align(
      alignment: Alignment.centerLeft,
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _maxWidth),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                for (var value = Score.min; value <= Score.max; value++)
                  Expanded(
                    child: ScoreSlot(
                      value: value,
                      palette: palette,
                      name: name,
                      isSelected: selected?.value == value,
                      isDimmed: selected != null && selected!.value != value,
                      onTap: () => onPicked(Score(value)),
                    ),
                  ),
              ],
            ),
            if (showEnds)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: OrbitSpacing.sm,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Flexible: a large system font wraps them.
                    Flexible(child: Text(lowLabel, style: endStyle)),
                    const SizedBox(width: OrbitSpacing.sm),
                    Flexible(
                      child: Text(
                        highLabel,
                        textAlign: TextAlign.end,
                        style: endStyle,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
