import 'package:flutter/foundation.dart';

/// One notification to put on the phone.
@immutable
final class ReminderMessage {
  const ReminderMessage({
    required this.id,
    required this.at,
    required this.title,
    required this.body,
  });

  final int id;

  /// When it shows, in UTC.
  final DateTime at;
  final String title;
  final String body;
}

/// The phone's notifications, as mood reminders need them (vault: D047).
/// Behind an interface, so tests and Windows need no plugin.
abstract interface class ReminderNotifications {
  /// Whether this device gives reminders: phones only.
  bool get isSupported;

  /// Asks the phone for permission, where it needs asking; true if allowed.
  Future<bool> requestPermission();

  /// Whether notifications are allowed now: they can be turned off in the
  /// phone's settings at any time.
  Future<bool> isAllowed();

  /// Replaces every waiting reminder with [messages].
  Future<void> replaceAll(List<ReminderMessage> messages);

  /// A tap on a reminder while Orbit runs.
  Stream<void> get taps;

  /// Whether Orbit was started by tapping a reminder.
  Future<bool> openedByTap();
}
