/// Xiaomi's Autostart switch, as far as Orbit can tell (vault: D043).
enum AutostartState {
  /// Not a Xiaomi phone: widget taps reach Orbit anyway.
  notNeeded,
  allowed,
  blocked,

  /// A Xiaomi phone where the switch can't be read.
  unknown;

  /// Whether widget taps may be lost.
  bool get mayBlockTaps => this == blocked || this == unknown;
}

/// Getting the home-screen widget working (vault: D043): placing it, and on
/// Xiaomi phones, the Autostart switch. Behind an interface for tests.
abstract interface class WidgetSetup {
  /// Whether the launcher can place the widget when asked.
  Future<bool> canPin();

  /// Asks the launcher to place the widget; it shows its own popup.
  Future<void> pin();

  /// Whether the widget is on a home screen.
  Future<bool> isOnHomeScreen();

  Future<AutostartState> autostart();

  /// Opens the Autostart page; false if nothing could be opened.
  Future<bool> openAutostart();
}
