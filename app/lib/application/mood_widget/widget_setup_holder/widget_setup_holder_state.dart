part of 'widget_setup_holder_cubit.dart';

@freezed
abstract class WidgetSetupHolderState with _$WidgetSetupHolderState {
  const factory WidgetSetupHolderState({
    /// Only Android has the widget; elsewhere the section isn't shown.
    @Default(false) bool isSupported,
    @Default(false) bool isLoaded,
    @Default(false) bool canPin,
    @Default(false) bool onHomeScreen,
    @Default(AutostartState.notNeeded) AutostartState autostart,
  }) = _WidgetSetupHolderState;
}
