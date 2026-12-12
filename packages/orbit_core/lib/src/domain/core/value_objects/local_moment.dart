import 'package:meta/meta.dart';
import 'package:orbit_core/src/domain/core/clock.dart';
import 'package:orbit_core/src/domain/core/value_objects/local_date.dart';

/// A moment as it was lived: the real instant (UTC) plus the device's UTC
/// offset when it was logged (vault: D006 Time and dates).
///
/// Shown, grouped into days and analysed using its own offset, so travelling
/// never moves an entry. [inOffset] gives the same instant in another zone
/// for the "16:00 your time" caption.
@immutable
final class LocalMoment implements Comparable<LocalMoment> {
  LocalMoment({required DateTime utc, required this.offset})
    : utc = utc.toUtc() {
    RangeError.checkValueInInterval(
      offset.inMinutes,
      -maxOffsetMinutes,
      maxOffsetMinutes,
      'offset',
    );
  }

  factory LocalMoment.now(Clock clock) =>
      LocalMoment(utc: clock.nowUtc(), offset: clock.currentUtcOffset());

  /// Rebuilds a stored moment.
  factory LocalMoment.fromStorage(int utcMillis, int offsetMinutes) =>
      LocalMoment(
        utc: DateTime.fromMillisecondsSinceEpoch(utcMillis, isUtc: true),
        offset: Duration(minutes: offsetMinutes),
      );

  /// A wall-clock time on a given offset, e.g. "20:00 on 11 Dec at UTC+8".
  factory LocalMoment.fromLocal(DateTime wallTime, Duration offset) {
    final asUtc = DateTime.utc(
      wallTime.year,
      wallTime.month,
      wallTime.day,
      wallTime.hour,
      wallTime.minute,
      wallTime.second,
      wallTime.millisecond,
    );
    return LocalMoment(utc: asUtc.subtract(offset), offset: offset);
  }

  /// Real offsets range from UTC−12 to UTC+14; the database allows ±18 h.
  static const int maxOffsetMinutes = 18 * 60;

  final DateTime utc;
  final Duration offset;

  int get utcMillis => utc.millisecondsSinceEpoch;
  int get offsetMinutes => offset.inMinutes;

  /// The wall-clock time where it was logged. A [DateTime] flagged UTC whose
  /// fields (hour, day…) are the local values; not a real instant.
  DateTime get wallTime => utc.add(offset);

  /// The day it belongs to.
  LocalDate get date => LocalDate.of(wallTime);

  /// The same instant seen from another offset.
  LocalMoment inOffset(Duration other) => LocalMoment(utc: utc, offset: other);

  /// True when it was logged in a different zone than [currentOffset].
  bool isInOtherZone(Duration currentOffset) => offset != currentOffset;

  /// Ordered by the real instant.
  @override
  int compareTo(LocalMoment other) => utc.compareTo(other.utc);

  @override
  bool operator ==(Object other) =>
      other is LocalMoment && other.utc == utc && other.offset == offset;

  @override
  int get hashCode => Object.hash(utc, offset);

  @override
  String toString() {
    final sign = offset.isNegative ? '-' : '+';
    final minutes = offset.inMinutes.abs();
    final hh = (minutes ~/ 60).toString().padLeft(2, '0');
    final mm = (minutes % 60).toString().padLeft(2, '0');
    return '${wallTime.toIso8601String().replaceFirst('Z', '')}$sign$hh:$mm';
  }
}
