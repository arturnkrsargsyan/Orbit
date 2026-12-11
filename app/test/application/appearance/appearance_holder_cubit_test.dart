import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:orbit/application/appearance/appearance_holder_cubit.dart';
import 'package:orbit_core/orbit_core.dart';
import 'package:orbit_core/testing.dart';

void main() {
  test('starts with the system theme', () {
    expect(
      AppearanceHolderCubit(FakeSettingsRepository()).state.theme,
      ThemePreference.system,
    );
  });

  blocTest<AppearanceHolderCubit, AppearanceHolderState>(
    'load emits the saved theme',
    build: () => AppearanceHolderCubit(
      FakeSettingsRepository(theme: ThemePreference.dark),
    ),
    act: (cubit) => cubit.load(),
    expect: () => [const AppearanceHolderState(theme: ThemePreference.dark)],
  );

  blocTest<AppearanceHolderCubit, AppearanceHolderState>(
    'load keeps the system theme when reading fails',
    build: () => AppearanceHolderCubit(_FailingSettingsRepository()),
    act: (cubit) => cubit.load(),
    expect: () => <AppearanceHolderState>[],
  );

  final saved = FakeSettingsRepository();
  blocTest<AppearanceHolderCubit, AppearanceHolderState>(
    'setTheme changes and saves the theme',
    build: () => AppearanceHolderCubit(saved),
    act: (cubit) => cubit.setTheme(ThemePreference.light),
    expect: () => [const AppearanceHolderState(theme: ThemePreference.light)],
    verify: (_) => expect(saved.savedTheme, ThemePreference.light),
  );
}

class _FailingSettingsRepository extends FakeSettingsRepository {
  @override
  FutureResult<ThemePreference> getThemePreference() async =>
      const Left(UnexpectedFailure('disk error'));
}
