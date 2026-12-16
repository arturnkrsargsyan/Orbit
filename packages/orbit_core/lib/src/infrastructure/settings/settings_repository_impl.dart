import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:orbit_core/src/domain/core/result.dart';
import 'package:orbit_core/src/domain/people/people_sort.dart';
import 'package:orbit_core/src/domain/settings/appearance.dart';
import 'package:orbit_core/src/domain/settings/i_settings_repository.dart';
import 'package:orbit_core/src/domain/settings/sync_on_open.dart';
import 'package:orbit_core/src/infrastructure/core/guard.dart';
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

  static ThemePreference _parseTheme(String? value) =>
      ThemePreference.values.asNameMap()[value] ?? ThemePreference.system;
}
