import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit_core/orbit_core.dart';

/// Which colours the circles use.
enum ScorePalette {
  /// The mood scale, blue to orange: mood and interaction ratings.
  mood,

  /// One accent colour, light to strong: closeness. The mood scale stays
  /// reserved for how things feel, so a low closeness never looks "bad".
  accent,
}

/// A 1–10 scale as numbered circles, low to high: mood, rating, closeness.
///
/// One row, or two rows (1–5, 6–10) when a screen is too narrow for ten
/// comfortable circles. Each circle's tap area is the full slot.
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

  /// The narrowest slot that still fits the smallest circle, its gap and
  /// the selection ring (24 + 4 + 2 = 30). Ten slots narrower than this
  /// (a screen under ~360 wide, after card padding) wrap into two rows.
  static const double _minSlotWidth =
      _ScaleSlot.minDiameter + _ScaleSlot.gap + _ScaleSlot.ringWidth;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final twoRows = constraints.maxWidth / 10 < _minSlotWidth;

        Widget row(int from, int to) => Row(
          children: [
            for (var value = from; value <= to; value++)
              Expanded(
                child: _ScaleSlot(
                  value: value,
                  palette: palette,
                  name: name,
                  isSelected: selected?.value == value,
                  isDimmed: selected != null && selected!.value != value,
                  onTap: () => onPicked(Score(value)),
                ),
              ),
          ],
        );

        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (twoRows) ...[row(1, 5), row(6, 10)] else row(1, 10),
            if (showEnds)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: OrbitSpacing.xs,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (final label in [lowLabel, highLabel])
                      Text(
                        label,
                        style: context.text.labelSmall?.copyWith(
                          color: context.colors.textSecondary,
                        ),
                      ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

/// One number of the scale. Takes a plain 1–10 int: it only draws the number
/// and its colour, and the picker hands out the [Score] on tap.
class _ScaleSlot extends StatefulWidget {
  const _ScaleSlot({
    required this.value,
    required this.palette,
    required this.name,
    required this.isSelected,
    required this.isDimmed,
    required this.onTap,
  });

  /// Circle size range: shrinks with the slot on narrow screens, capped so
  /// it doesn't balloon on wide ones.
  static const double minDiameter = 24;
  static const double maxDiameter = 40;

  /// Space kept between neighbouring circles.
  static const double gap = OrbitSpacing.xs;

  /// The selection ring, drawn outside the circle.
  static const double ringWidth = 2;

  /// Taller than the circle so the whole slot is an easy tap target
  /// (Material asks for at least 48).
  static const double height = 56;

  final int value;
  final ScorePalette palette;
  final String name;
  final bool isSelected;
  final bool isDimmed;
  final VoidCallback onTap;

  @override
  State<_ScaleSlot> createState() => _ScaleSlotState();
}

class _ScaleSlotState extends State<_ScaleSlot> {
  bool _pressed = false;

  static const _duration = Duration(milliseconds: 160);

  /// Pressed circles shrink a little, the picked one grows: quick feedback
  /// that reads without looking at the number.
  static const double _pressedScale = 0.86;
  static const double _selectedScale = 1.12;

  /// The other circles fade back while one is picked.
  static const double _dimmedOpacity = 0.45;

  void _setPressed(bool value) {
    if (_pressed != value) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final value = widget.value;
    final fill = switch (widget.palette) {
      ScorePalette.mood => colors.mood(value),
      ScorePalette.accent => Color.lerp(
        colors.accentSoft,
        colors.accent,
        (value - Score.min) / (Score.max - Score.min),
      )!,
    };
    final scale = _pressed
        ? _pressedScale
        : (widget.isSelected ? _selectedScale : 1.0);

    return Semantics(
      button: true,
      selected: widget.isSelected,
      label: '${widget.name} $value of ${Score.max}',
      excludeSemantics: true,
      child: MouseRegion(
        // A pointer over each number, as over any button (D039).
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => _setPressed(true),
          onTapCancel: () => _setPressed(false),
          onTapUp: (_) => _setPressed(false),
          onTap: () {
            HapticFeedback.selectionClick();
            widget.onTap();
          },
          child: SizedBox(
            height: _ScaleSlot.height,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final diameter =
                    (constraints.maxWidth -
                            _ScaleSlot.gap -
                            _ScaleSlot.ringWidth)
                        .clamp(_ScaleSlot.minDiameter, _ScaleSlot.maxDiameter);
                return Center(
                  child: AnimatedScale(
                    scale: scale,
                    duration: _duration,
                    curve: Curves.easeOutBack,
                    child: AnimatedOpacity(
                      opacity: widget.isDimmed ? _dimmedOpacity : 1,
                      duration: _duration,
                      child: AnimatedContainer(
                        duration: _duration,
                        width: diameter,
                        height: diameter,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: fill,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: widget.isSelected
                                ? colors.textPrimary
                                : Colors.transparent,
                            width: _ScaleSlot.ringWidth,
                            strokeAlign: BorderSide.strokeAlignOutside,
                          ),
                        ),
                        child: Text(
                          '$value',
                          style: context.text.labelLarge?.copyWith(
                            color: ColorContrast.textOn(fill),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
