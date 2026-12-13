import 'package:orbit_core/orbit_core.dart';

/// When a new entry starts: now, or on a past [day] at the current time of
/// day there (logging something for yesterday evening from Today's
/// yesterday page starts at "yesterday, now-ish", easy to adjust).
LocalMoment startMoment(Clock clock, {LocalDate? day}) {
  final now = LocalMoment.now(clock);
  if (day == null || day == now.date) return now;
  final wall = now.wallTime;
  return LocalMoment.fromLocal(
    DateTime(day.year, day.month, day.day, wall.hour, wall.minute),
    now.offset,
  );
}
