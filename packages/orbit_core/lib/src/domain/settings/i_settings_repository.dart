import 'package:fpdart/fpdart.dart';
import 'package:orbit_core/src/domain/core/result.dart';
import 'package:orbit_core/src/domain/settings/appearance.dart';

/// Local, per-device preferences. Never synced.
abstract interface class ISettingsRepository {
  /// The saved theme, or [ThemePreference.system] if none was saved.
  FutureResult<ThemePreference> getThemePreference();

  Stream<ThemePreference> watchThemePreference();

  FutureResult<Unit> setThemePreference(ThemePreference preference);
}
