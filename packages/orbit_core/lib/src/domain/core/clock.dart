/// The single source of "now" in Orbit.
///
/// Every timestamp is stored in UTC together with the UTC offset at the
/// moment it was logged (vault: D006 Time and dates). Nothing in the app calls
/// `DateTime.now()` directly, so tests can control time with a fake clock.
abstract interface class Clock {
  /// The current moment, in UTC.
  DateTime nowUtc();

  /// The device's offset from UTC right now, e.g. `+04:00` in Yerevan.
  Duration currentUtcOffset();
}
