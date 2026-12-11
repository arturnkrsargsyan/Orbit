import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/appearance/appearance_holder_cubit.dart';
import 'package:orbit/presentation/app/app.dart';
import 'package:orbit/presentation/core/router/app_router.dart';
import 'package:orbit_core/orbit_core.dart';
import 'package:orbit_core/testing.dart';

/// Registers test doubles in GetIt and pumps the whole app.
Future<void> pumpOrbitApp(
  WidgetTester tester, {
  FakeClock? clock,
  FakeSettingsRepository? settings,
  Size size = const Size(400, 800),
}) async {
  final getIt = GetIt.instance;
  await getIt.reset();
  getIt
    ..registerSingleton<Clock>(clock ?? FakeClock())
    ..registerSingleton<AppRouter>(AppRouter())
    ..registerSingleton<ISettingsRepository>(
      settings ?? FakeSettingsRepository(),
    )
    ..registerLazySingleton<AppearanceHolderCubit>(
      () => AppearanceHolderCubit(getIt<ISettingsRepository>()),
    );
  await getIt<AppearanceHolderCubit>().load();

  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(const OrbitApp());
  await tester.pumpAndSettle();
}
