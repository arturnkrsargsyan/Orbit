import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/appearance/appearance_holder_cubit.dart';
import 'package:orbit/application/developer/sample_data_performer_cubit.dart';
import 'package:orbit/application/moods/day_moods_watcher/day_moods_watcher_cubit.dart';
import 'package:orbit/application/moods/mood_form_holder/mood_form_holder_cubit.dart';
import 'package:orbit/application/moods/mood_performer/mood_performer_cubit.dart';
import 'package:orbit/application/moods/mood_tags_watcher/mood_tags_watcher_cubit.dart';
import 'package:orbit/application/people/people_watcher/people_watcher_cubit.dart';
import 'package:orbit/application/people/person_form_holder/person_form_holder_cubit.dart';
import 'package:orbit/application/people/person_performer/person_performer_cubit.dart';
import 'package:orbit/application/people/person_tags_watcher/person_tags_watcher_cubit.dart';
import 'package:orbit/application/people/person_watcher/person_watcher_cubit.dart';
import 'package:orbit/presentation/app/app.dart';
import 'package:orbit/presentation/core/router/app_router.dart';
import 'package:orbit_core/orbit_core.dart';
import 'package:orbit_core/testing.dart';

/// Registers test doubles in GetIt and pumps the whole app.
Future<void> pumpOrbitApp(
  WidgetTester tester, {
  FakeClock? clock,
  FakeSettingsRepository? settings,
  FakeTagRepository? tags,
  FakeMoodRepository? moods,
  FakePersonRepository? people,
  FakeInteractionRepository? interactions,
  Size size = const Size(400, 800),
}) async {
  final getIt = GetIt.instance;
  await getIt.reset();
  final tagRepository = tags ?? FakeTagRepository();
  final testClock = clock ?? FakeClock();
  getIt
    ..registerSingleton<Clock>(testClock)
    ..registerSingleton<AppRouter>(AppRouter())
    ..registerSingleton<ISettingsRepository>(
      settings ?? FakeSettingsRepository(),
    )
    ..registerSingleton<ITagRepository>(tagRepository)
    ..registerSingleton<IMoodRepository>(
      moods ?? FakeMoodRepository(tags: tagRepository),
    )
    ..registerSingleton<IPersonRepository>(
      people ?? FakePersonRepository(tags: tagRepository, clock: testClock),
    )
    ..registerSingleton<IInteractionRepository>(
      interactions ?? FakeInteractionRepository(),
    )
    ..registerLazySingleton<AppearanceHolderCubit>(
      () => AppearanceHolderCubit(getIt<ISettingsRepository>()),
    )
    ..registerFactory<DayMoodsWatcherCubit>(
      () => DayMoodsWatcherCubit(getIt<IMoodRepository>(), getIt<Clock>()),
    )
    ..registerFactory<MoodFormHolderCubit>(
      () => MoodFormHolderCubit(getIt<ITagRepository>(), getIt<Clock>()),
    )
    ..registerFactory<MoodPerformerCubit>(
      () => MoodPerformerCubit(getIt<IMoodRepository>()),
    )
    ..registerFactory<MoodTagsWatcherCubit>(
      () => MoodTagsWatcherCubit(getIt<ITagRepository>()),
    )
    ..registerFactory<PeopleWatcherCubit>(
      () => PeopleWatcherCubit(
        getIt<IPersonRepository>(),
        getIt<IInteractionRepository>(),
        getIt<ISettingsRepository>(),
        getIt<Clock>(),
      ),
    )
    ..registerFactory<PersonWatcherCubit>(
      () => PersonWatcherCubit(getIt<IPersonRepository>()),
    )
    ..registerFactory<PersonFormHolderCubit>(
      () => PersonFormHolderCubit(
        getIt<IPersonRepository>(),
        getIt<ITagRepository>(),
      ),
    )
    ..registerFactory<PersonPerformerCubit>(
      () => PersonPerformerCubit(getIt<IPersonRepository>()),
    )
    ..registerFactory<PersonTagsWatcherCubit>(
      () => PersonTagsWatcherCubit(getIt<ITagRepository>()),
    )
    ..registerFactory<SampleDataPerformerCubit>(
      () => SampleDataPerformerCubit(
        getIt<IMoodRepository>(),
        getIt<IPersonRepository>(),
        getIt<ITagRepository>(),
        getIt<Clock>(),
      ),
    );
  await getIt<AppearanceHolderCubit>().load();

  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  // Start from an empty tree, so a second call doesn't reuse the old app
  // (and the old dependencies inside it).
  await tester.pumpWidget(const SizedBox());
  await tester.pumpWidget(const OrbitApp());
  await tester.pumpAndSettle();
}
