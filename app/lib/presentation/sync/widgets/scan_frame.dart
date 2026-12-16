import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';

/// Where the scanner is, as the frame shows it.
enum ScanStatus {
  /// Looking: a line sweeps the window.
  searching,

  /// A pairing code was read: the frame turns the accent colour and a
  /// check appears.
  found,

  /// A code that isn't Orbit's: the frame flashes the error colour.
  wrong,
}

/// The window drawn over the camera: the rest dimmed, corner marks, and
/// what [status] says (vault: D041).
class ScanFrame extends StatefulWidget {
  const ScanFrame({required this.status, super.key});

  final ScanStatus status;

  /// The window's share of the shorter side, leaving the code room to fit.
  static const double windowShare = 0.7;

  /// Big enough for a code held a hand's length away, no bigger.
  static const double maxWindow = 300;

  @override
  State<ScanFrame> createState() => _ScanFrameState();
}

/// Stateful for the sweeping line and the found pop.
class _ScanFrameState extends State<ScanFrame> with TickerProviderStateMixin {
  /// One sweep down or up: slow enough to read as calm.
  static const Duration _sweep = Duration(milliseconds: 1800);

  /// The pop when a code is found.
  static const Duration _pop = Duration(milliseconds: 360);

  /// How far the window grows at the top of the pop.
  static const double _popScale = 1.06;

  /// The check's size against the window.
  static const double _checkShare = 0.28;

  late final AnimationController _line = AnimationController(
    vsync: this,
    duration: _sweep,
  );
  late final AnimationController _found = AnimationController(
    vsync: this,
    duration: _pop,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _follow();
  }

  @override
  void didUpdateWidget(ScanFrame oldWidget) {
    super.didUpdateWidget(oldWidget);
    _follow();
  }

  void _follow() {
    // Reduced motion: the frame stays still and the colours still speak.
    final still = MediaQuery.disableAnimationsOf(context);
    if (widget.status == ScanStatus.searching && !still) {
      if (!_line.isAnimating) _line.repeat(reverse: true);
    } else {
      _line.stop();
    }
    if (widget.status == ScanStatus.found) {
      if (still) {
        _found.value = 1;
      } else if (!_found.isAnimating && _found.value == 0) {
        _found.forward();
      }
    } else {
      _found.value = 0;
    }
  }

  @override
  void dispose() {
    _line.dispose();
    _found.dispose();
    super.dispose();
  }

  Color _colorFor(BuildContext context) => switch (widget.status) {
    // White reads on any camera picture.
    ScanStatus.searching => Colors.white,
    ScanStatus.found => context.colors.accent,
    ScanStatus.wrong => Theme.of(context).colorScheme.error,
  };

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final side = math.min(
          constraints.biggest.shortestSide * ScanFrame.windowShare,
          ScanFrame.maxWindow,
        );
        return TweenAnimationBuilder<Color?>(
          tween: ColorTween(end: _colorFor(context)),
          duration: _pop,
          builder: (context, color, _) => AnimatedBuilder(
            animation: Listenable.merge([_line, _found]),
            builder: (context, _) {
              // Up and back down over the pop.
              final pop = math.sin(_found.value * math.pi);
              return CustomPaint(
                size: constraints.biggest,
                painter: _ScanFramePainter(
                  side: side * (1 + (_popScale - 1) * pop),
                  color: color ?? Colors.white,
                  line: widget.status == ScanStatus.searching
                      ? Curves.easeInOut.transform(_line.value)
                      : null,
                ),
                child: Center(
                  child: Opacity(
                    opacity: _found.value,
                    child: Transform.scale(
                      scale: _found.value,
                      child: Icon(
                        Icons.check_circle,
                        size: side * _checkShare,
                        color: color,
                        semanticLabel: widget.status == ScanStatus.found
                            ? 'Code found'
                            : null,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class _ScanFramePainter extends CustomPainter {
  _ScanFramePainter({required this.side, required this.color, this.line});

  /// The window's side.
  final double side;
  final Color color;

  /// Where the sweeping line is, 0 at the top to 1 at the bottom; none when
  /// not looking.
  final double? line;

  /// How much the camera outside the window is dimmed.
  static const double _dim = 0.55;

  /// Each corner mark's length against the window.
  static const double _cornerShare = 0.16;
  static const double _stroke = 4;

  /// The line stays off the corner marks.
  static const double _lineInset = OrbitSpacing.lg;

  @override
  void paint(Canvas canvas, Size size) {
    final window = Rect.fromCenter(
      center: size.center(Offset.zero),
      width: side,
      height: side,
    );
    final rounded = RRect.fromRectAndRadius(
      window,
      const Radius.circular(OrbitRadii.lg),
    );
    canvas.drawPath(
      Path.combine(
        PathOperation.difference,
        Path()..addRect(Offset.zero & size),
        Path()..addRRect(rounded),
      ),
      Paint()..color = Colors.black.withValues(alpha: _dim),
    );

    final corners = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = _stroke
      ..strokeCap = StrokeCap.round;
    final length = side * _cornerShare;
    const r = OrbitRadii.lg;
    for (final (dx, dy) in const [(-1, -1), (1, -1), (-1, 1), (1, 1)]) {
      final x = dx < 0 ? window.left : window.right;
      final y = dy < 0 ? window.top : window.bottom;
      // One rounded corner: along the side, round the corner, down the other.
      canvas.drawPath(
        Path()
          ..moveTo(x, y - dy * (r + length))
          ..lineTo(x, y - dy * r)
          ..arcToPoint(
            Offset(x - dx * r, y),
            radius: const Radius.circular(r),
            clockwise: dx * dy > 0,
          )
          ..lineTo(x - dx * (r + length), y),
        corners,
      );
    }

    final at = line;
    if (at != null) {
      final y = window.top + _lineInset + (side - 2 * _lineInset) * at;
      final left = window.left + _lineInset;
      final right = window.right - _lineInset;
      canvas.drawLine(
        Offset(left, y),
        Offset(right, y),
        Paint()
          ..strokeWidth = _stroke / 2
          ..shader = LinearGradient(
            colors: [
              color.withValues(alpha: 0),
              color,
              color.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromLTRB(left, y, right, y + 1)),
      );
    }
  }

  @override
  bool shouldRepaint(_ScanFramePainter old) =>
      old.side != side || old.color != color || old.line != line;
}
