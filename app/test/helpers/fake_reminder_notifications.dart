import 'dart:async';

import 'package:orbit/application/reminders/reminder_notifications.dart';

/// Records the reminders put on the "phone".
class FakeReminderNotifications implements ReminderNotifications {
  FakeReminderNotifications({
    this.isSupported = true,
    this.allowed = true,
    this.launchedByTap = false,
  });

  @override
  final bool isSupported;

  /// What the phone answers when asked, and says when checked.
  bool allowed;
  bool launchedByTap;
  int permissionRequests = 0;

  /// What is scheduled now.
  List<ReminderMessage> scheduled = const [];
  int replacements = 0;
  final _taps = StreamController<void>.broadcast();

  /// Taps a reminder while the app runs.
  void tap() => _taps.add(null);

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    return allowed;
  }

  @override
  Future<bool> isAllowed() async => allowed;

  @override
  Future<void> replaceAll(List<ReminderMessage> messages) async {
    replacements++;
    scheduled = messages;
  }

  @override
  Stream<void> get taps => _taps.stream;

  @override
  Future<bool> openedByTap() async => launchedByTap;
}
