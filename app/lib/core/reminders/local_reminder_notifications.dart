import 'dart:async';
import 'dart:developer';
import 'dart:ui' show Color;

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:injectable/injectable.dart';
import 'package:orbit/application/reminders/reminder_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

/// [ReminderNotifications] through `flutter_local_notifications`
/// (vault: D047). Android and iOS only; Windows never gives reminders.
@LazySingleton(as: ReminderNotifications)
class LocalReminderNotifications implements ReminderNotifications {
  final _plugin = FlutterLocalNotificationsPlugin();
  final _taps = StreamController<void>.broadcast();

  /// Started on first use: the widget's background process plans too and
  /// needs the plugin ready there as well.
  late final Future<void> _ready = _plugin.initialize(
    settings: const InitializationSettings(
      // The solid one-colour icon, which Android paints white in the status
      // bar and tints in the shade (vault: D051).
      android: AndroidInitializationSettings(_smallIcon),
      // Permission is asked when reminders are turned on, not at start.
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    ),
    onDidReceiveNotificationResponse: (_) => _taps.add(null),
  );

  static const String _smallIcon = 'ic_notification';

  /// The icon's tint in the shade: the clay accent. Phones that ignore an
  /// app's colour for ordinary notifications show it white instead.
  static const Color _clay = Color(0xFFEC7A5C);

  /// One channel, which Android shows in the app's notification settings.
  static const AndroidNotificationDetails _android = AndroidNotificationDetails(
    'mood_reminders',
    'Mood reminders',
    channelDescription: 'Gentle reminders to log how you feel',
    icon: _smallIcon,
    color: _clay,
  );

  static const NotificationDetails _details = NotificationDetails(
    android: _android,
    iOS: DarwinNotificationDetails(),
  );

  bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  bool get _isIos => !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  AndroidFlutterLocalNotificationsPlugin? get _androidPlugin => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  IOSFlutterLocalNotificationsPlugin? get _iosPlugin => _plugin
      .resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin
      >();

  @override
  bool get isSupported => _isAndroid || _isIos;

  @override
  Future<bool> requestPermission() async {
    if (!isSupported) return false;
    await _ready;
    if (_isAndroid) {
      return await _androidPlugin?.requestNotificationsPermission() ?? false;
    }
    return await _iosPlugin?.requestPermissions(alert: true, sound: true) ??
        false;
  }

  @override
  Future<bool> isAllowed() async {
    if (!isSupported) return false;
    await _ready;
    if (_isAndroid) {
      return await _androidPlugin?.areNotificationsEnabled() ?? false;
    }
    final options = await _iosPlugin?.checkPermissions();
    return options?.isEnabled ?? false;
  }

  @override
  Future<void> replaceAll(List<ReminderMessage> messages) async {
    if (!isSupported) return;
    await _ready;
    await _plugin.cancelAll();
    for (final message in messages) {
      try {
        await _plugin.zonedSchedule(
          id: message.id,
          // UTC instants: the plan already worked out local times, so no
          // time zone database is needed.
          scheduledDate: tz.TZDateTime.from(message.at, tz.UTC),
          notificationDetails: _details,
          // A few minutes late is fine for a reminder; exact alarms need a
          // permission Android 14 discourages.
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          title: message.title,
          body: message.body,
        );
      } on Object catch (error) {
        // One that turned past while planning mustn't stop the rest.
        log('Reminder ${message.id}: $error');
      }
    }
  }

  @override
  Stream<void> get taps => _taps.stream;

  @override
  Future<bool> openedByTap() async {
    if (!isSupported) return false;
    await _ready;
    final launch = await _plugin.getNotificationAppLaunchDetails();
    return launch?.didNotificationLaunchApp ?? false;
  }
}
