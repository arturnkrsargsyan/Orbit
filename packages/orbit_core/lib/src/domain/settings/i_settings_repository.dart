import 'package:fpdart/fpdart.dart';
import 'package:orbit_core/src/domain/core/result.dart';
import 'package:orbit_core/src/domain/people/people_sort.dart';
import 'package:orbit_core/src/domain/reminders/reminder_settings.dart';
import 'package:orbit_core/src/domain/settings/appearance.dart';
import 'package:orbit_core/src/domain/settings/sync_on_open.dart';
import 'package:orbit_core/src/domain/settings/widget_prompts.dart';

/// Local, per-device preferences. Never synced.
abstract interface class ISettingsRepository {
  /// The saved theme, or [ThemePreference.system] if none was saved.
  FutureResult<ThemePreference> getThemePreference();

  Stream<ThemePreference> watchThemePreference();

  FutureResult<Unit> setThemePreference(ThemePreference preference);

  /// The saved People order, or [PeopleSort.name] if none was saved.
  FutureResult<PeopleSort> getPeopleSort();
  FutureResult<Unit> setPeopleSort(PeopleSort sort);

  /// Whether the map's legend is open (vault: D055); open until closed
  /// once.
  FutureResult<bool> getMapLegendOpen();
  FutureResult<Unit> setMapLegendOpen({required bool open});

  /// Whether the welcome on first launch was shown (vault: D038).
  FutureResult<bool> getWelcomeSeen();
  FutureResult<Unit> setWelcomeSeen();

  /// The phone's choice about syncing on open, or [SyncOnOpen.ask] if none
  /// was saved.
  FutureResult<SyncOnOpen> getSyncOnOpen();
  FutureResult<Unit> setSyncOnOpen(SyncOnOpen choice);

  /// What was already said about the home-screen widget; nothing at first.
  FutureResult<WidgetPrompts> getWidgetPrompts();
  FutureResult<Unit> setWidgetPrompts(WidgetPrompts prompts);

  /// The mood reminders (vault: D047); all off if none were saved.
  FutureResult<ReminderSettings> getReminderSettings();
  FutureResult<Unit> setReminderSettings(ReminderSettings settings);
}
