import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/core/ui/widgets/score_picker.dart';
import 'package:orbit_core/orbit_core.dart';

/// One number of a [ScorePicker]; the whole slot is its tap area. Takes a
/// plain 1–10 int: it only draws the number and its colour, and the picker
/// hands out the [Score] on tap.
///
/// Stateful for the moment it is held down.
class ScoreSlot extends StatefulWidget {
  const ScoreSlot({
    required this.value,
    required this.palette,
    required this.name,
    required this.isSelected,
    required this.isDimmed,
    required this.onTap,
    super.key,
  });

  /// Taller than the circle: ten slots across a phone are narrow, so the
  /// height is what makes a number easier to hit.
  static const double height = 56;

  final int value;
  final ScorePalette palette;
  final String name;
  final bool isSelected;
  final bool isDimmed;
  final VoidCallback onTap;

  @override
  State<ScoreSlot> createState() => _ScoreSlotState();
}

class _ScoreSlotState extends State<ScoreSlot> {
  bool _pressed = false;

  static const _duration = Duration(milliseconds: 160);

  /// The circle fills its slot on a phone, and stops growing here on wide
  /// screens.
  static const double _maxDiameter = 40;

  /// Space between neighbouring circles, enough for the picked one to grow
  /// to [_selectedScale] with its ring without touching them.
  static const double _gap = OrbitSpacing.xs;

  /// The selection ring, drawn outside the circle.
  static const double _ringWidth = 2;

  /// Pressed circles shrink a little, the picked one grows: quick feedback
  /// that reads without looking at the number.
  static const double _pressedScale = 0.86;
  static const double _selectedScale = 1.08;

  /// The other circles step back while one is picked, but stay easy to
  /// read: the ring and the size already say which one it is.
  static const double _dimmedOpacity = 0.7;

  void _setPressed(bool value) {
    if (_pressed != value) setState(() => _pressed = value);
  }

  void _tap() {
    HapticFeedback.selectionClick();
    widget.onTap();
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
          onTap: _tap,
          child: SizedBox(
            height: ScoreSlot.height,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final diameter = min(constraints.maxWidth - _gap, _maxDiameter);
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
                            width: _ringWidth,
                            strokeAlign: BorderSide.strokeAlignOutside,
                          ),
                        ),
                        // Shrinks only when it must: "10" on a 320 phone, or
                        // with a large system font.
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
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
