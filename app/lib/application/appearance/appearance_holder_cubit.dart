import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:orbit_core/orbit_core.dart';

part 'appearance_holder_cubit.freezed.dart';
part 'appearance_holder_state.dart';

/// Holds the appearance settings for the whole app and saves changes.
@lazySingleton
class AppearanceHolderCubit extends Cubit<AppearanceHolderState> {
  AppearanceHolderCubit(this._settings) : super(const AppearanceHolderState());

  final ISettingsRepository _settings;

  /// Loads the saved theme. If reading fails, keeps the system theme.
  Future<void> load() async {
    final result = await _settings.getThemePreference();
    result.match((_) {}, (theme) => emit(state.copyWith(theme: theme)));
  }

  /// Shows the theme at once, then saves it. A failed save keeps the theme
  /// for this session; it simply isn't remembered.
  Future<void> setTheme(ThemePreference theme) async {
    emit(state.copyWith(theme: theme));
    await _settings.setThemePreference(theme);
  }
}
