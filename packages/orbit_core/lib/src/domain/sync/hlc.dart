import 'package:meta/meta.dart';
import 'package:orbit_core/src/domain/core/clock.dart';

/// A hybrid logical clock value: wall-clock milliseconds, a counter for
/// changes within the same millisecond (or while the clock lags), and the ID
/// of the device that made the change (vault: D009 Sync conflicts).
///
/// Its text form sorts the same way as the values themselves, so the newest
/// change can be found with a plain `MAX(hlc)` in SQL.
@immutable
final class Hlc implements Comparable<Hlc> {
  const Hlc({required this.millis, required this.counter, required this.node})
    : assert(millis >= 0, 'millis must not be negative'),
      assert(
        counter >= 0 && counter <= maxCounter,
        'counter must be within 0..$maxCounter',
      );

  /// Parses the text form, e.g. `000001765432100000-00000-<device id>`.
  factory Hlc.parse(String text) {
    final match = _pattern.firstMatch(text);
    if (match == null) throw FormatException('Not an HLC value', text);
    return Hlc(
      millis: int.parse(match.group(1)!),
      counter: int.parse(match.group(2)!),
      node: match.group(3)!,
    );
  }

  /// Like [Hlc.parse], but returns `null` for `null` or malformed text.
  static Hlc? tryParse(String? text) {
    if (text == null) return null;
    try {
      return Hlc.parse(text);
    } on FormatException {
      return null;
    }
  }

  static const int maxCounter = 99999;
  static const int _millisDigits = 15;
  static const int _counterDigits = 5;
  static final RegExp _pattern = RegExp(r'^(\d{15})-(\d{5})-(.+)$');

  final int millis;
  final int counter;
  final String node;

  @override
  int compareTo(Hlc other) {
    final byMillis = millis.compareTo(other.millis);
    if (byMillis != 0) return byMillis;
    final byCounter = counter.compareTo(other.counter);
    if (byCounter != 0) return byCounter;
    return node.compareTo(other.node);
  }

  bool operator >(Hlc other) => compareTo(other) > 0;
  bool operator <(Hlc other) => compareTo(other) < 0;

  @override
  bool operator ==(Object other) =>
      other is Hlc &&
      other.millis == millis &&
      other.counter == counter &&
      other.node == node;

  @override
  int get hashCode => Object.hash(millis, counter, node);

  @override
  String toString() =>
      '${millis.toString().padLeft(_millisDigits, '0')}'
      '-${counter.toString().padLeft(_counterDigits, '0')}'
      '-$node';
}

/// Issues [Hlc] values for this device.
///
/// Every value it returns is greater than any value it returned or received
/// before, even if the device clock jumps backwards.
class HlcClock {
  HlcClock({required this._clock, required this._node, Hlc? last})
    : _lastMillis = last?.millis ?? 0,
      _lastCounter = last?.counter ?? 0;

  final Clock _clock;
  final String _node;
  int _lastMillis;
  int _lastCounter;

  /// A new value for a change made on this device.
  Hlc tick() {
    final physical = _clock.nowUtc().millisecondsSinceEpoch;
    if (physical > _lastMillis) {
      _lastMillis = physical;
      _lastCounter = 0;
    } else {
      _lastCounter = _nextCounter(_lastCounter);
    }
    return _current();
  }

  /// Takes in a value received from another device (sync or import), so
  /// later local changes order after it. Returns the updated local value.
  Hlc receive(Hlc remote) {
    final physical = _clock.nowUtc().millisecondsSinceEpoch;
    final millis = [
      _lastMillis,
      remote.millis,
      physical,
    ].reduce((a, b) => a > b ? a : b);

    final int counter;
    if (millis == _lastMillis && millis == remote.millis) {
      counter = _nextCounter(
        _lastCounter > remote.counter ? _lastCounter : remote.counter,
      );
    } else if (millis == _lastMillis) {
      counter = _nextCounter(_lastCounter);
    } else if (millis == remote.millis) {
      counter = _nextCounter(remote.counter);
    } else {
      counter = 0;
    }

    _lastMillis = millis;
    _lastCounter = counter;
    return _current();
  }

  Hlc _current() =>
      Hlc(millis: _lastMillis, counter: _lastCounter, node: _node);

  static int _nextCounter(int counter) {
    if (counter >= Hlc.maxCounter) {
      throw StateError('HLC counter overflow: too many changes in 1 ms');
    }
    return counter + 1;
  }
}
