import 'package:fpdart/fpdart.dart';
import 'package:orbit_core/src/domain/core/result.dart';
import 'package:orbit_core/src/domain/people/people_sort.dart';
import 'package:orbit_core/src/domain/settings/appearance.dart';

/// Local, per-device preferences. Never synced.
abstract interface class ISettingsRepository {
  /// The saved theme, or [ThemePreference.system] if none was saved.
  FutureResult<ThemePreference> getThemePreference();

  Stream<ThemePreference> watchThemePreference();

  FutureResult<Unit> setThemePreference(ThemePreference preference);

  /// The saved People order, or [PeopleSort.name] if none was saved.
  FutureResult<PeopleSort> getPeopleSort();
  FutureResult<Unit> setPeopleSort(PeopleSort sort);

  /// Whether the welcome on first launch was shown (vault: D038).
  FutureResult<bool> getWelcomeSeen();
  FutureResult<Unit> setWelcomeSeen();
}
