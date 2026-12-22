import 'dart:convert';

import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:orbit_core/src/domain/core/result.dart';
import 'package:orbit_core/src/domain/people/people_sort.dart';
import 'package:orbit_core/src/domain/reminders/reminder_settings.dart';
import 'package:orbit_core/src/domain/settings/appearance.dart';
import 'package:orbit_core/src/domain/settings/i_settings_repository.dart';
import 'package:orbit_core/src/domain/settings/sync_on_open.dart';
import 'package:orbit_core/src/domain/settings/widget_prompts.dart';
import 'package:orbit_core/src/infrastructure/core/guard.dart';
import 'package:orbit_core/src/infrastructure/settings/reminder_settings_json.dart';
import 'package:orbit_core/src/infrastructure/settings/settings_store.dart';

@LazySingleton(as: ISettingsRepository)
class SettingsRepositoryImpl implements ISettingsRepository {
  SettingsRepositoryImpl(this._store);

  final SettingsStore _store;

  @override
  FutureResult<ThemePreference> getThemePreference() => guard(
    'read the theme',
    () async => _parseTheme(await _store.read(SettingKeys.themePreference)),
  );

  @override
  Stream<ThemePreference> watchThemePreference() =>
      _store.watch(SettingKeys.themePreference).map(_parseTheme);

  @override
  FutureResult<Unit> setThemePreference(ThemePreference preference) =>
      guard('save the theme', () async {
        await _store.write(SettingKeys.themePreference, preference.name);
        return unit;
      });

  @override
  FutureResult<PeopleSort> getPeopleSort() => guard(
    'read the people order',
    () async =>
        PeopleSort.values.asNameMap()[await _store.read(
          SettingKeys.peopleSort,
        )] ??
        PeopleSort.name,
  );

  @override
  FutureResult<Unit> setPeopleSort(PeopleSort sort) =>
      guard('save the people order', () async {
        await _store.write(SettingKeys.peopleSort, sort.name);
        return unit;
      });

  @override
  FutureResult<bool> getMapLegendOpen() => guard(
    'read whether the legend is open',
    () async => await _store.read(SettingKeys.mapLegendClosed) == null,
  );

  @override
  FutureResult<Unit> setMapLegendOpen({required bool open}) =>
      guard('save whether the legend is open', () async {
        await _flag(SettingKeys.mapLegendClosed, !open);
        return unit;
      });

  @override
  FutureResult<bool> getWelcomeSeen() => guard(
    'read whether the welcome was seen',
    () async => await _store.read(SettingKeys.welcomeSeen) != null,
  );

  @override
  FutureResult<Unit> setWelcomeSeen() => guard('note the welcome', () async {
    await _store.write(SettingKeys.welcomeSeen, 'true');
    return unit;
  });

  @override
  FutureResult<SyncOnOpen> getSyncOnOpen() => guard(
    'read the sync choice',
    () async =>
        SyncOnOpen.values.asNameMap()[await _store.read(
          SettingKeys.syncOnOpen,
        )] ??
        SyncOnOpen.ask,
  );

  @override
  FutureResult<Unit> setSyncOnOpen(SyncOnOpen choice) =>
      guard('save the sync choice', () async {
        await _store.write(SettingKeys.syncOnOpen, choice.name);
        return unit;
      });

  @override
  FutureResult<WidgetPrompts> getWidgetPrompts() =>
      guard('read the widget prompts', () async {
        final quiet = int.tryParse(
          await _store.read(SettingKeys.autostartQuietUntil) ?? '',
        );
        return WidgetPrompts(
          suggested: await _store.read(SettingKeys.widgetSuggested) != null,
          autostartQuietUntil: quiet == null
              ? null
              : DateTime.fromMillisecondsSinceEpoch(quiet, isUtc: true),
          autostartConfirmed:
              await _store.read(SettingKeys.autostartConfirmed) != null,
        );
      });

  @override
  FutureResult<Unit> setWidgetPrompts(WidgetPrompts prompts) =>
      guard('save the widget prompts', () async {
        await _flag(SettingKeys.widgetSuggested, prompts.suggested);
        await _flag(SettingKeys.autostartConfirmed, prompts.autostartConfirmed);
        final quiet = prompts.autostartQuietUntil;
        if (quiet == null) {
          await _store.delete(SettingKeys.autostartQuietUntil);
        } else {
          await _store.write(
            SettingKeys.autostartQuietUntil,
            '${quiet.toUtc().millisecondsSinceEpoch}',
          );
        }
        return unit;
      });

  @override
  FutureResult<ReminderSettings> getReminderSettings() =>
      guard('read the reminders', () async {
        final saved = await _store.read(SettingKeys.reminders);
        if (saved == null) return const ReminderSettings();
        return ReminderSettingsJson.fromJson(
          jsonDecode(saved) as Map<String, Object?>,
        );
      });

  @override
  FutureResult<Unit> setReminderSettings(ReminderSettings settings) =>
      guard('save the reminders', () async {
        await _store.write(
          SettingKeys.reminders,
          jsonEncode(ReminderSettingsJson.toJson(settings)),
        );
        return unit;
      });

  /// A yes/no kept as present or absent, like the welcome.
  Future<void> _flag(String key, bool on) =>
      on ? _store.write(key, 'true') : _store.delete(key);

  static ThemePreference _parseTheme(String? value) =>
      ThemePreference.values.asNameMap()[value] ?? ThemePreference.system;
}
