import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:orbit_core/orbit_core.dart';

part 'appearance_holder_cubit.freezed.dart';
part 'appearance_holder_state.dart';

/// Holds the appearance settings for the whole app.
///
/// In memory for now; persisted once the settings table exists (Stage 01).
@lazySingleton
class AppearanceHolderCubit extends Cubit<AppearanceHolderState> {
  AppearanceHolderCubit() : super(const AppearanceHolderState());

  void setTheme(ThemePreference theme) => emit(state.copyWith(theme: theme));
}
