import 'package:orbit_core/src/domain/core/clock.dart';

/// A [Clock] that only moves when told to.
class FakeClock implements Clock {
  FakeClock({DateTime? nowUtc, this.utcOffset = Duration.zero})
    : _nowUtc = (nowUtc ?? DateTime.utc(2026, 1, 1, 12)).toUtc();

  DateTime _nowUtc;

  /// The offset returned by [currentUtcOffset]. Change it to simulate travel.
  Duration utcOffset;

  @override
  DateTime nowUtc() => _nowUtc;

  @override
  Duration currentUtcOffset() => utcOffset;

  /// Moves time forward by [duration].
  void advance(Duration duration) => _nowUtc = _nowUtc.add(duration);

  /// Jumps to [nowUtc].
  void setNow(DateTime nowUtc) => _nowUtc = nowUtc.toUtc();
}
