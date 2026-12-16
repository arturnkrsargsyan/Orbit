import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/ui/layout/breakpoints.dart';

/// Keeps a reading page at [OrbitBreakpoints.readable] in the middle of a
/// wide window (vault: D039). It doesn't shrink the scroll view, so the
/// mouse wheel scrolls anywhere on the page: lists below add [insetOf] to
/// their side padding instead (see [ReadablePadding]).
class ReadableWidth extends StatelessWidget {
  const ReadableWidth({required this.child, super.key});

  final Widget child;

  /// The extra side padding that centres the content; 0 on phones.
  static double insetOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_ReadableInset>()?.inset ?? 0;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => _ReadableInset(
        inset: math.max(
          0,
          (constraints.maxWidth - OrbitBreakpoints.readable) / 2,
        ),
        child: child,
      ),
    );
  }
}

class _ReadableInset extends InheritedWidget {
  const _ReadableInset({required this.inset, required super.child});

  final double inset;

  @override
  bool updateShouldNotify(_ReadableInset old) => old.inset != inset;
}

extension ReadablePadding on EdgeInsets {
  /// This padding plus the side inset of the nearest [ReadableWidth].
  EdgeInsets readable(BuildContext context) {
    final inset = ReadableWidth.insetOf(context);
    return copyWith(left: left + inset, right: right + inset);
  }
}
