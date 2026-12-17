import 'package:orbit_core/orbit_core.dart';

/// The home-screen widget, as the app sees it (vault: D043). Behind an
/// interface, so tests and platforms without the widget need no plugin.
abstract interface class MoodWidget {
  /// Whether this platform has the widget (Android for now).
  bool get isSupported;

  /// Lets the widget's taps reach Dart in the background.
  Future<void> listenForTaps();

  /// Shows [latest] as the widget's "Last" line; none with `null`.
  Future<void> show(MoodEntry? latest);
}
