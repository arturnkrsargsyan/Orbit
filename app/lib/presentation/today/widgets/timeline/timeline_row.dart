import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';

/// How a row's dot on the timeline looks.
enum TimelineDot {
  /// A filled dot: a mood.
  filled,

  /// A ring: an interaction, so it reads as "something that happened"
  /// rather than "how you felt".
  ring,
}

/// One row of Today's timeline: the time, the line with the row's dot, and
/// [content]. Moods and interactions differ only in content and dot.
class TimelineRow extends StatelessWidget {
  const TimelineRow({
    required this.time,
    required this.dot,
    required this.dotColor,
    required this.isFirst,
    required this.isLast,
    required this.isHighlighted,
    required this.semanticsLabel,
    required this.onTap,
    required this.content,
    super.key,
  });

  /// Already formatted for the user's 12/24-hour setting.
  final String time;
  final TimelineDot dot;
  final Color dotColor;
  final bool isFirst;
  final bool isLast;

  /// Just saved: a short glow.
  final bool isHighlighted;

  /// The whole row, read as one by screen readers.
  final String semanticsLabel;
  final VoidCallback onTap;
  final Widget content;

  /// How much of a note shows before it's cut: enough for a thought, while
  /// a day with several still fits a screen or two.
  static const int noteLines = 3;

  /// Fits "12:45 PM" in the 12-hour style; 24-hour times use less.
  static const double _timeWidth = 76;

  /// The column the vertical line and the dot are drawn in.
  static const double _railWidth = 20;

  /// Space between the row's highlight edge and its content.
  static const double _rowPadding = OrbitSpacing.sm;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    // Rounded and inset from the card's edges, so hover never reaches the
    // card's corners.
    final row = InkWell(
      onTap: onTap,
      borderRadius: OrbitRadii.mdAll,
      // The line is painted behind the whole row rather than inside its own
      // column: a CustomPaint takes its child's size, so the line spans the
      // full row height (however long the note) in one normal layout pass.
      // A column of its own would need IntrinsicHeight to learn that height,
      // which lays every row out twice.
      child: CustomPaint(
        painter: _RailPainter(
          lineX: _rowPadding + _timeWidth + _railWidth / 2,
          color: colors.border,
          dot: dot,
          dotColor: dotColor,
          lineAbove: !isFirst,
          lineBelow: !isLast,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: _rowPadding),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: _timeWidth,
                child: Padding(
                  padding: const EdgeInsets.only(top: OrbitSpacing.md),
                  child: Text(
                    time,
                    style: context.text.labelMedium?.copyWith(
                      color: colors.textSecondary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
              // Room for the line and dot painted behind the row.
              const SizedBox(width: _railWidth),
              const SizedBox(width: OrbitSpacing.md),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: OrbitSpacing.sm + OrbitSpacing.xxs,
                  ),
                  child: content,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return Semantics(
      button: true,
      label: semanticsLabel,
      hint: 'Edit',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: OrbitSpacing.sm),
        child: _Glow(isOn: isHighlighted, color: colors.accentSoft, child: row),
      ),
    );
  }
}

/// The vertical line through the rows, with the row's dot, painted at
/// [lineX] across the row's full height. Rows sit edge to edge, so the
/// pieces join into one continuous line.
class _RailPainter extends CustomPainter {
  const _RailPainter({
    required this.lineX,
    required this.color,
    required this.dot,
    required this.dotColor,
    required this.lineAbove,
    required this.lineBelow,
  });

  final double lineX;
  final Color color;
  final TimelineDot dot;
  final Color dotColor;
  final bool lineAbove;
  final bool lineBelow;

  static const double _dotRadius = 7;

  /// A ring is drawn this thick, inside the same radius as a dot.
  static const double _ringWidth = 3;

  /// Level with the time label: its top padding plus half its line height
  /// (labelMedium is 18 high).
  static const double _dotCenterY = OrbitSpacing.md + 9;

  @override
  void paint(Canvas canvas, Size size) {
    final x = lineX;
    final line = Paint()
      ..color = color
      ..strokeWidth = 2;
    // The line stops at a ring's edge, so its middle stays open.
    final gap = dot == TimelineDot.ring ? _dotRadius : 0.0;
    if (lineAbove) {
      canvas.drawLine(Offset(x, 0), Offset(x, _dotCenterY - gap), line);
    }
    if (lineBelow) {
      canvas.drawLine(
        Offset(x, _dotCenterY + gap),
        Offset(x, size.height),
        line,
      );
    }
    final center = Offset(x, _dotCenterY);
    switch (dot) {
      case TimelineDot.filled:
        canvas.drawCircle(center, _dotRadius, Paint()..color = dotColor);
      case TimelineDot.ring:
        canvas.drawCircle(
          center,
          _dotRadius - _ringWidth / 2,
          Paint()
            ..color = dotColor
            ..style = PaintingStyle.stroke
            ..strokeWidth = _ringWidth,
        );
    }
  }

  @override
  bool shouldRepaint(_RailPainter old) =>
      old.lineX != lineX ||
      old.color != color ||
      old.dot != dot ||
      old.dotColor != dotColor ||
      old.lineAbove != lineAbove ||
      old.lineBelow != lineBelow;
}

/// A soft background that fades out, marking the entry just saved.
class _Glow extends StatelessWidget {
  const _Glow({required this.isOn, required this.color, required this.child});

  final bool isOn;
  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!isOn) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 1, end: 0),
      duration: const Duration(milliseconds: 1600),
      curve: Curves.easeInCubic,
      builder: (context, t, child) => DecoratedBox(
        decoration: BoxDecoration(
          color: color.withValues(alpha: color.a * t),
          borderRadius: OrbitRadii.mdAll,
        ),
        child: child,
      ),
      child: child,
    );
  }
}
