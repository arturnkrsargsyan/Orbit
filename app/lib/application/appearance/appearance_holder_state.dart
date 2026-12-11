part of 'appearance_holder_cubit.dart';

@freezed
abstract class AppearanceHolderState with _$AppearanceHolderState {
  const factory AppearanceHolderState({
    @Default(ThemePreference.system) ThemePreference theme,
  }) = _AppearanceHolderState;
}
