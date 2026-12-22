import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:orbit/application/mood_widget/widget_setup.dart';
import 'package:orbit/application/reminders/reminder_notifications.dart';
import 'package:orbit/application/reminders/reminder_scheduler.dart';
import 'package:orbit_core/orbit_core.dart';

part 'reminder_settings_holder_cubit.freezed.dart';
part 'reminder_settings_holder_state.dart';

/// Settings → Reminders (vault: D047): every change is saved and
/// planned at once.
@injectable
class ReminderSettingsHolderCubit extends Cubit<ReminderSettingsHolderState> {
  ReminderSettingsHolderCubit(
    this._settings,
    this._notifications,
    this._scheduler,
    this._setup,
  ) : super(
        ReminderSettingsHolderState(isSupported: _notifications.isSupported),
      );

  final ISettingsRepository _settings;
  final ReminderNotifications _notifications;
  final ReminderScheduler _scheduler;
  final WidgetSetup _setup;

  /// Reads where things stand; again on coming back from the phone's
  /// settings.
  Future<void> load() async {
    if (!_notifications.isSupported) return;
    final settings = (await _settings.getReminderSettings()).toNullable();
    if (settings == null) return;
    final blocked = settings.anyOn && !await _notifications.isAllowed();
    final autostart = await _setup.autostart();
    if (isClosed) return;
    emit(
      ReminderSettingsHolderState(
        isSupported: true,
        isLoaded: true,
        settings: settings,
        notificationsBlocked: blocked,
        autostart: autostart,
      ),
    );
  }

  Future<void> setDaily({required bool on}) =>
      _change((s) => s.copyWith(dailyOn: on));

  Future<void> setCheckIns({required bool on}) =>
      _change((s) => s.copyWith(checkInsOn: on));

  Future<void> setFollowUp({required bool on}) =>
      _change((s) => s.copyWith(followUpOn: on));

  Future<void> setCheckInsPerDay(int count) => _change(
    (s) => s.copyWith(
      checkInsPerDay: count.clamp(
        ReminderSettings.minCheckInsPerDay,
        ReminderSettings.maxCheckInsPerDay,
      ),
    ),
  );

  /// Ignored unless [start] is before [end]: an empty window has no room
  /// for a check-in.
  Future<void> setWindow(ReminderTime start, ReminderTime end) async {
    if (start.compareTo(end) >= 0) return;
    await _change((s) => s.copyWith(windowStart: start, windowEnd: end));
  }

  /// Up to [ReminderSettings.maxDailyTimes]; a time already there isn't
  /// added twice.
  Future<void> addDailyTime(ReminderTime time) => _change((s) {
    if (s.dailyTimes.contains(time) ||
        s.dailyTimes.length >= ReminderSettings.maxDailyTimes) {
      return s;
    }
    return s.copyWith(dailyTimes: [...s.dailyTimes, time]..sort());
  });

  Future<void> changeDailyTime(ReminderTime from, ReminderTime to) =>
      _change((s) {
        if (s.dailyTimes.contains(to)) return s;
        return s.copyWith(
          dailyTimes: [for (final t in s.dailyTimes) t == from ? to : t]
            ..sort(),
        );
      });

  /// The last time stays: turn daily reminders off instead.
  Future<void> removeDailyTime(ReminderTime time) => _change((s) {
    if (s.dailyTimes.length <= 1) return s;
    return s.copyWith(dailyTimes: [...s.dailyTimes]..remove(time));
  });

  Future<bool> openAutostart() => _setup.openAutostart();

  Future<void> _change(
    ReminderSettings Function(ReminderSettings) change,
  ) async {
    if (!state.isLoaded) return;
    final before = state.settings;
    // Changing anything here answers the one-time suggestion too.
    final next = change(before).copyWith(suggested: true);
    if (next == before) return;
    var blocked = state.notificationsBlocked;
    // Turning the first one on is when the phone asks to allow them.
    if (!before.anyOn && next.anyOn) {
      blocked = !await _notifications.requestPermission();
      if (blocked) {
        if (!isClosed) emit(state.copyWith(notificationsBlocked: true));
        return;
      }
    }
    final saved = await _settings.setReminderSettings(next);
    if (saved.isLeft() || isClosed) return;
    emit(
      state.copyWith(
        settings: next,
        // With every kind off there's nothing to block.
        notificationsBlocked: next.anyOn && blocked,
      ),
    );
    await _scheduler.replan();
  }
}
