import 'dart:async';
import 'dart:developer';

import 'package:injectable/injectable.dart';
import 'package:orbit/application/reminders/reminder_notifications.dart';
import 'package:orbit/application/reminders/reminder_words.dart';
import 'package:orbit_core/orbit_core.dart';

/// Keeps the phone's reminders in step with the plan (vault: D047): plans
/// again on start, whenever the newest mood changes (logged here, from the
/// widget, synced, deleted) and when the settings change.
@lazySingleton
class ReminderScheduler {
  ReminderScheduler(
    this._settings,
    this._moods,
    this._notifications,
    this._clock,
  );

  final ISettingsRepository _settings;
  final IMoodRepository _moods;
  final ReminderNotifications _notifications;
  final Clock _clock;
  StreamSubscription<Result<MoodEntry?>>? _latest;

  /// One plan at a time: quick changes mustn't schedule over each other.
  Future<void> _queue = Future.value();

  void start() {
    if (!_notifications.isSupported) return;
    // The first event plans on start; every later one is a changed mood.
    _latest ??= _moods.watchLatest().listen((_) => unawaited(replan()));
  }

  /// Plans again from the saved settings and the newest mood.
  Future<void> replan() {
    if (!_notifications.isSupported) return Future.value();
    return _queue = _queue
        .then((_) => _replan())
        .catchError((Object error) => log('Reminders: $error'));
  }

  Future<void> _replan() async {
    // Unreadable settings: leave what's scheduled rather than guess.
    final settings = (await _settings.getReminderSettings()).toNullable();
    if (settings == null) return;
    final latest = (await _moods.watchLatest().first).toNullable();
    final plan = settings.anyOn
        ? ReminderPlanner.plan(
            settings: settings,
            nowUtc: _clock.nowUtc(),
            offset: _clock.currentUtcOffset(),
            latest: latest,
          )
        : const <PlannedReminder>[];
    await _notifications.replaceAll([
      for (final reminder in plan) ReminderWords.message(reminder),
    ]);
  }

  @disposeMethod
  Future<void> dispose() async {
    await _latest?.cancel();
    _latest = null;
  }
}
