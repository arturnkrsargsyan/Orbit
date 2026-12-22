part of 'widget_setup_holder_cubit.dart';

@freezed
abstract class WidgetSetupHolderState with _$WidgetSetupHolderState {
  const factory WidgetSetupHolderState({
    /// Phones only; elsewhere the row isn't shown. Known from the start, so
    /// Settings doesn't jump when the rest is read.
    @Default(false) bool isSupported,
    @Default(false) bool isLoaded,
    @Default(false) bool canPin,
    @Default(false) bool onHomeScreen,
    @Default(AutostartState.notNeeded) AutostartState autostart,
  }) = _WidgetSetupHolderState;
}
