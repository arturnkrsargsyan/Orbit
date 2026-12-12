import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/core/utils/date_labels.dart';
import 'package:orbit_core/orbit_core.dart';

/// The day's moods in time order, oldest first, on a thin vertical line.
class MoodTimeline extends StatelessWidget {
  const MoodTimeline({
    required this.moods,
    required this.currentOffset,
    required this.onTap,
    this.highlightedId,
    this.rowKeys = const {},
    super.key,
  });

  final List<MoodEntry> moods;

  /// The device's offset now; entries logged in another zone get a globe.
  final Duration currentOffset;
  final ValueChanged<MoodEntry> onTap;

  /// A just-saved mood, shown with a short glow.
  final String? highlightedId;

  /// Keys for rows, so the screen can scroll to one.
  final Map<String, GlobalKey> rowKeys;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: OrbitSpacing.sm),
        child: Column(
          children: [
            for (var i = 0; i < moods.length; i++)
              _FadeIn(
                key: ValueKey(moods[i].id),
                child: _MoodRow(
                  key: rowKeys[moods[i].id],
                  mood: moods[i],
                  isFirst: i == 0,
                  isLast: i == moods.length - 1,
                  isInOtherZone: moods[i].moment.isInOtherZone(currentOffset),
                  isHighlighted: moods[i].id == highlightedId,
                  onTap: () => onTap(moods[i]),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _MoodRow extends StatelessWidget {
  const _MoodRow({
    required this.mood,
    required this.isFirst,
    required this.isLast,
    required this.isInOtherZone,
    required this.isHighlighted,
    required this.onTap,
    super.key,
  });

  final MoodEntry mood;
  final bool isFirst;
  final bool isLast;
  final bool isInOtherZone;
  final bool isHighlighted;
  final VoidCallback onTap;

  /// Fits "12:45 PM" in the 12-hour style; 24-hour times use less.
  static const double _timeWidth = 76;

  /// The column the vertical line and the dot are drawn in.
  static const double _railWidth = 20;

  /// Space between the row's highlight edge and its content.
  static const double _rowPadding = OrbitSpacing.sm;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final score = mood.score.value;
    final time = context.formatTime(mood.moment.wallTime);
    final tags = mood.tags.map((t) => t.label).join(' · ');
    final note = mood.note;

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
          dotColor: colors.mood(score),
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
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text('Mood $score', style: context.text.titleSmall),
                          if (isInOtherZone) ...[
                            const SizedBox(width: OrbitSpacing.xs),
                            Tooltip(
                              message:
                                  'Logged at '
                                  '${DateLabels.utcOffset(mood.moment.offset)}',
                              child: Icon(
                                Icons.public,
                                size: 14,
                                color: colors.textSecondary,
                              ),
                            ),
                          ],
                        ],
                      ),
                      if (tags.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: OrbitSpacing.xxs),
                          child: Text(
                            tags,
                            style: context.text.bodySmall?.copyWith(
                              color: colors.textSecondary,
                            ),
                          ),
                        ),
                      if (note != null)
                        Padding(
                          padding: const EdgeInsets.only(top: OrbitSpacing.xxs),
                          child: Text(
                            note,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: context.text.bodyMedium,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return Semantics(
      button: true,
      label:
          'Mood $score at $time'
          '${tags.isEmpty ? '' : ', $tags'}'
          '${note == null ? '' : ', $note'}',
      hint: 'Edit',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: OrbitSpacing.sm),
        child: _Glow(isOn: isHighlighted, color: colors.accentSoft, child: row),
      ),
    );
  }
}

/// The vertical line through the rows, with the mood's dot, painted at
/// [lineX] across the row's full height. Rows sit edge to edge, so the
/// pieces join into one continuous line.
class _RailPainter extends CustomPainter {
  const _RailPainter({
    required this.lineX,
    required this.color,
    required this.dotColor,
    required this.lineAbove,
    required this.lineBelow,
  });

  final double lineX;
  final Color color;
  final Color dotColor;
  final bool lineAbove;
  final bool lineBelow;

  static const double _dotRadius = 7;

  /// Level with the time label: its top padding plus half its line height
  /// (labelMedium is 16 high).
  static const double _dotCenterY = OrbitSpacing.md + 8;

  @override
  void paint(Canvas canvas, Size size) {
    final x = lineX;
    final line = Paint()
      ..color = color
      ..strokeWidth = 2;
    if (lineAbove) {
      canvas.drawLine(Offset(x, 0), Offset(x, _dotCenterY), line);
    }
    if (lineBelow) {
      canvas.drawLine(Offset(x, _dotCenterY), Offset(x, size.height), line);
    }
    canvas.drawCircle(
      Offset(x, _dotCenterY),
      _dotRadius,
      Paint()..color = dotColor,
    );
  }

  @override
  bool shouldRepaint(_RailPainter old) =>
      old.lineX != lineX ||
      old.color != color ||
      old.dotColor != dotColor ||
      old.lineAbove != lineAbove ||
      old.lineBelow != lineBelow;
}

/// Fades and slides a row in the first time it is built.
class _FadeIn extends StatelessWidget {
  const _FadeIn({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, (1 - t) * 8),
          child: child,
        ),
      ),
      child: child,
    );
  }
}

/// A soft background that fades out, marking the mood just saved.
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
