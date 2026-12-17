import 'package:orbit/application/mood_widget/widget_setup.dart';

/// A launcher and phone that do what they're told.
class FakeWidgetSetup implements WidgetSetup {
  FakeWidgetSetup({
    this.pinSupported = true,
    this.onHomeScreen = false,
    this.autostartState = AutostartState.notNeeded,
  });

  bool pinSupported;
  bool onHomeScreen;
  AutostartState autostartState;
  int pins = 0;
  int autostartOpens = 0;

  @override
  Future<bool> canPin() async => pinSupported;

  /// Placing it puts it on the home screen.
  @override
  Future<void> pin() async {
    pins++;
    onHomeScreen = true;
  }

  @override
  Future<bool> isOnHomeScreen() async => onHomeScreen;

  @override
  Future<AutostartState> autostart() async => autostartState;

  @override
  Future<bool> openAutostart() async {
    autostartOpens++;
    return true;
  }
}
