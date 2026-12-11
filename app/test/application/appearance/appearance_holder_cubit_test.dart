import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit/application/appearance/appearance_holder_cubit.dart';
import 'package:orbit_core/orbit_core.dart';

void main() {
  test('starts with the system theme', () {
    expect(AppearanceHolderCubit().state.theme, ThemePreference.system);
  });

  blocTest<AppearanceHolderCubit, AppearanceHolderState>(
    'setTheme changes the theme',
    build: AppearanceHolderCubit.new,
    act: (cubit) => cubit.setTheme(ThemePreference.dark),
    expect: () => [const AppearanceHolderState(theme: ThemePreference.dark)],
  );
}
