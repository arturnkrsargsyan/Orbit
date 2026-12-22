part of 'reminder_settings_holder_cubit.dart';

@freezed
abstract class ReminderSettingsHolderState with _$ReminderSettingsHolderState {
  const factory ReminderSettingsHolderState({
    /// Phones only; elsewhere the row isn't shown. Known from the start, so
    /// Settings doesn't jump when the rest is read.
    @Default(false) bool isSupported,
    @Default(false) bool isLoaded,
    @Default(ReminderSettings()) ReminderSettings settings,

    /// The phone doesn't allow Orbit's notifications: reminders can't show
    /// until they're allowed in its settings.
    @Default(false) bool notificationsBlocked,

    /// Xiaomi and the like stop reminders without Autostart, as they do the
    /// widget's taps.
    @Default(AutostartState.notNeeded) AutostartState autostart,
  }) = _ReminderSettingsHolderState;
}
