import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:orbit/di/locator.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit_core/orbit_core.dart';

/// How the day moved, as one coloured bar from midnight to midnight.
///
/// Each mood colours the bar from its time until the next mood; today the
/// colour stops at "now". Small marks under the bar show when interactions
/// happened, so "the mood dropped after that call" can be seen. Kept simple on purpose (no chart package); a real
/// chart may replace it after the final review (vault: Open questions).
class DayStrip extends StatefulWidget {
  const DayStrip({
    required this.moods,
    required this.isToday,
    this.interactionTimes = const [],
    super.key,
  });

  /// Oldest first; at least one.
  final List<MoodEntry> moods;
  final bool isToday;

  /// When the day's interactions happened.
  final List<LocalMoment> interactionTimes;

  @override
  State<DayStrip> createState() => _DayStripState();
}

class _DayStripState extends State<DayStrip> {
  Timer? _minuteTimer;

  @override
  void initState() {
    super.initState();
    _syncTimer();
  }

  @override
  void didUpdateWidget(DayStrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isToday != widget.isToday) _syncTimer();
  }

  /// Today the "now" end of the bar moves, so repaint once a minute.
  void _syncTimer() {
    _minuteTimer?.cancel();
    _minuteTimer = widget.isToday
        ? Timer.periodic(const Duration(minutes: 1), (_) => setState(() {}))
        : null;
  }

  @override
  void dispose() {
    _minuteTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final moods = widget.moods;
    final first = moods.first.score.value;
    final last = moods.last.score.value;
    final summary = moods.length == 1
        ? (widget.isToday ? 'One mood so far' : 'One mood that day')
        : widget.isToday
        ? 'Started at $first · now $last'
        : 'Started at $first · ended at $last';
    final interactionCount = widget.interactionTimes.length;
    final spoken = interactionCount == 0
        ? summary
        : '$summary, $interactionCount '
              '${interactionCount == 1 ? 'interaction' : 'interactions'}';

    // Wall-clock minutes of "now" (today only), never before the last mood.
    final nowMinutes = widget.isToday
        ? _minutesOf(LocalMoment.now(Locator.clock).wallTime)
              .clamp(_minutesOf(moods.last.moment.wallTime), _dayMinutes)
        : null;

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          OrbitSpacing.lg,
          OrbitSpacing.md,
          OrbitSpacing.lg,
          OrbitSpacing.md,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text('Your day', style: context.text.titleMedium),
                const Spacer(),
                Flexible(
                  child: Text(
                    summary,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.labelMedium?.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: OrbitSpacing.md),
            Semantics(
              label: spoken,
              child: TweenAnimationBuilder<double>(
                // The bar fills in from the left once, when it first appears.
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 600),
                curve: Curves.easeOutCubic,
                builder: (context, reveal, _) => CustomPaint(
                  // Taller than the bar: room for the "now" line to stick
                  // out above and the interaction marks below.
                  size: const Size.fromHeight(_StripPainter.height),
                  painter: _StripPainter(
                    segments: _segments(moods, nowMinutes),
                    marks: [
                      for (final m in moods) _minutesOf(m.moment.wallTime),
                    ],
                    interactionMarks: [
                      for (final moment in widget.interactionTimes)
                        _minutesOf(moment.wallTime),
                    ],
                    nowMinutes: nowMinutes,
                    colors: colors,
                    reveal: reveal,
                  ),
                ),
              ),
            ),
            const SizedBox(height: OrbitSpacing.xs),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (final hour in const ['00', '06', '12', '18', '24'])
                  Text(
                    hour,
                    style: context.text.labelSmall?.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static const int _dayMinutes = 24 * 60;

  static int _minutesOf(DateTime wall) => wall.hour * 60 + wall.minute;

  /// Each mood from its time to the next mood (or to now / midnight).
  List<_Segment> _segments(List<MoodEntry> moods, int? nowMinutes) => [
    for (var i = 0; i < moods.length; i++)
      _Segment(
        start: _minutesOf(moods[i].moment.wallTime),
        end: i + 1 < moods.length
            ? _minutesOf(moods[i + 1].moment.wallTime)
            : (nowMinutes ?? _dayMinutes),
        score: moods[i].score.value,
      ),
  ];
}

class _Segment {
  const _Segment({required this.start, required this.end, required this.score});

  final int start;
  final int end;
  final int score;
}

class _StripPainter extends CustomPainter {
  _StripPainter({
    required this.segments,
    required this.marks,
    required this.interactionMarks,
    required this.nowMinutes,
    required this.colors,
    required this.reveal,
  });

  final List<_Segment> segments;
  final List<int> marks;
  final List<int> interactionMarks;
  final int? nowMinutes;
  final OrbitColors colors;

  /// 0–1: the bar fills in from the left when it first appears.
  final double reveal;

  static const double _barHeight = 10;

  /// How far the "now" line sticks out above and below the bar.
  static const double _overhang = 2;

  /// The bar with the "now" line's overhang, and the interaction marks
  /// under it.
  static const double height =
      _overhang + _barHeight + _markGap + 2 * _interactionMarkRadius;

  /// Between the bar and the interaction marks.
  static const double _markGap = 2;

  static const double _interactionMarkRadius = 2;
  static const double _day = 24 * 60;

  /// Half-width of the soft join between two moods' colours, as a share of
  /// the day (0.006 ≈ 9 minutes): enough to soften the edge, not to blur it.
  static const double _blend = 0.006;

  /// The small white dot marking when each mood was logged.
  static const double _markRadius = 2.2;

  @override
  void paint(Canvas canvas, Size size) {
    const top = _overhang;
    final bar = Rect.fromLTWH(0, top, size.width, _barHeight);
    final shape = RRect.fromRectAndRadius(
      bar,
      const Radius.circular(_barHeight / 2),
    );
    canvas.drawRRect(shape, Paint()..color = colors.surfaceMuted);

    // The coloured part, as one gradient with soft joins between moods.
    final colorsAlong = <Color>[];
    final stops = <double>[];
    void add(double at, Color color) {
      final t = at.clamp(0.0, 1.0);
      stops.add(stops.isEmpty ? t : (t < stops.last ? stops.last : t));
      colorsAlong.add(color);
    }

    final pieces = <(double, double, Color)>[];
    var cursor = 0.0;
    for (final s in segments) {
      final start = s.start / _day;
      final end = s.end / _day;
      if (start > cursor) pieces.add((cursor, start, colors.surfaceMuted));
      if (end > start) pieces.add((start, end, colors.mood(s.score)));
      cursor = end > cursor ? end : cursor;
    }
    if (cursor < 1) pieces.add((cursor, 1, colors.surfaceMuted));

    for (var i = 0; i < pieces.length; i++) {
      final (start, end, color) = pieces[i];
      final blend = ((end - start) / 2).clamp(0.0, _blend);
      add(i == 0 ? start : start + blend, color);
      add(i == pieces.length - 1 ? end : end - blend, color);
    }

    canvas
      ..save()
      ..clipRRect(shape)
      ..clipRect(Rect.fromLTWH(0, 0, size.width * reveal, size.height))
      ..drawRect(
        bar,
        Paint()
          ..shader = LinearGradient(
            colors: colorsAlong,
            stops: stops,
          ).createShader(bar),
      )
      ..restore();

    // A small dot where each mood was logged.
    final dot = Paint()..color = colors.surface;
    for (final minutes in marks) {
      final x = (minutes / _day * size.width).clamp(
        _barHeight / 2,
        size.width - _barHeight / 2,
      );
      if (x > size.width * reveal) continue;
      canvas.drawCircle(Offset(x, top + _barHeight / 2), _markRadius, dot);
    }

    // A small dot under the bar where each interaction happened.
    final interactionDot = Paint()..color = colors.textSecondary;
    const markY = top + _barHeight + _markGap + _interactionMarkRadius;
    for (final minutes in interactionMarks) {
      final x = (minutes / _day * size.width).clamp(
        _interactionMarkRadius,
        size.width - _interactionMarkRadius,
      );
      if (x > size.width * reveal) continue;
      canvas.drawCircle(
        Offset(x, markY),
        _interactionMarkRadius,
        interactionDot,
      );
    }

    final now = nowMinutes;
    if (now != null && reveal == 1) {
      final x = (now / _day * size.width).clamp(1.0, size.width - 1);
      canvas.drawLine(
        Offset(x, 0),
        Offset(x, top + _barHeight + _overhang),
        Paint()
          ..color = colors.textPrimary
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(_StripPainter old) =>
      old.reveal != reveal ||
      old.nowMinutes != nowMinutes ||
      old.colors != colors ||
      old.marks.length != marks.length ||
      old.interactionMarks.length != interactionMarks.length ||
      !_sameSegments(old.segments, segments);

  static bool _sameSegments(List<_Segment> a, List<_Segment> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i].start != b[i].start ||
          a[i].end != b[i].end ||
          a[i].score != b[i].score) {
        return false;
      }
    }
    return true;
  }
}
