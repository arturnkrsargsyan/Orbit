import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';

/// Frosted glass behind a bar: what scrolls underneath stays visible,
/// blurred and softened, so the bar feels light without being lost in the
/// content.
class FrostedBackground extends StatelessWidget {
  const FrostedBackground({this.child, this.showBorder = false, super.key});

  final Widget? child;

  /// A hairline at the bottom, for when content is underneath.
  final bool showBorder;

  /// Enough blur that text underneath can't be read and distract.
  static const double _blur = 16;

  /// Mostly the page colour: content shows through as a hint, not a
  /// competing layer.
  static const double _opacity = 0.82;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: _blur, sigmaY: _blur),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: colors.background.withValues(alpha: _opacity),
            border: showBorder
                ? Border(bottom: BorderSide(color: colors.border))
                : null,
          ),
          child: child,
        ),
      ),
    );
  }
}
