part of 'welcome_setup_holder_cubit.dart';

@freezed
abstract class WelcomeSetupHolderState with _$WelcomeSetupHolderState {
  const factory WelcomeSetupHolderState({
    /// Whether to show the widget page: phones with the widget.
    @Default(false) bool widgetSupported,

    /// Without it (iOS, some launchers) the page says how to add it by
    /// hand. Assumed until read, so the button doesn't flicker in.
    @Default(true) bool canPin,

    /// A Xiaomi phone: the widget also needs Autostart, asked later.
    @Default(false) bool needsAutostart,

    /// Whether to show the reminders page: phones only.
    @Default(false) bool remindersSupported,

    /// What "Turn on" will turn on; every kind until changed.
    @Default(ReminderNudges.allOn) ReminderSettings reminders,
  }) = _WelcomeSetupHolderState;
}
