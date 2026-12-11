import 'dart:async';

import 'package:fpdart/fpdart.dart';
import 'package:orbit_core/src/domain/core/result.dart';
import 'package:orbit_core/src/domain/settings/appearance.dart';
import 'package:orbit_core/src/domain/settings/i_settings_repository.dart';

/// An in-memory [ISettingsRepository].
class FakeSettingsRepository implements ISettingsRepository {
  FakeSettingsRepository({this._theme = ThemePreference.system});

  ThemePreference _theme;
  final _changes = StreamController<ThemePreference>.broadcast();

  /// What was saved last.
  ThemePreference get savedTheme => _theme;

  @override
  FutureResult<ThemePreference> getThemePreference() async => Right(_theme);

  @override
  Stream<ThemePreference> watchThemePreference() async* {
    yield _theme;
    yield* _changes.stream;
  }

  @override
  FutureResult<Unit> setThemePreference(ThemePreference preference) async {
    _theme = preference;
    _changes.add(preference);
    return const Right(unit);
  }

  Future<void> dispose() => _changes.close();
}
