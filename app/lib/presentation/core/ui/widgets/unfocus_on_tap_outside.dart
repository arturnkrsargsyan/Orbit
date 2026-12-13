import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

/// Closes the keyboard when you tap outside the field you're typing in,
/// everywhere in the app. Flutter only does that on desktop and web; on a
/// phone the field would otherwise keep the keyboard up.
///
/// A tap, not a scroll: if the finger moves further than a touch slop
/// between down and up, the field keeps focus, so you can scroll search
/// results while typing. Taps inside the field (its clear button
/// included) don't count as outside.
class UnfocusOnTapOutside extends StatefulWidget {
  const UnfocusOnTapOutside({required this.child, super.key});

  final Widget child;

  @override
  State<UnfocusOnTapOutside> createState() => _UnfocusOnTapOutsideState();
}

/// Stateful for where the last outside touch went down.
class _UnfocusOnTapOutsideState extends State<UnfocusOnTapOutside> {
  Offset? _downAt;

  @override
  Widget build(BuildContext context) {
    return Actions(
      actions: {
        // Overrides Flutter's default, which unfocuses on pointer down for
        // mice only; here the decision waits for the pointer up.
        EditableTextTapOutsideIntent:
            CallbackAction<EditableTextTapOutsideIntent>(
              onInvoke: (intent) => _downAt = intent.pointerDownEvent.position,
            ),
        EditableTextTapUpOutsideIntent:
            CallbackAction<EditableTextTapUpOutsideIntent>(
              onInvoke: (intent) {
                final downAt = _downAt;
                _downAt = null;
                final moved = downAt == null
                    ? 0.0
                    : (intent.pointerUpEvent.position - downAt).distance;
                if (moved < kTouchSlop) intent.focusNode.unfocus();
                return null;
              },
            ),
      },
      child: widget.child,
    );
  }
}
