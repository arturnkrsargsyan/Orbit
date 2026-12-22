import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/appearance/appearance_holder_cubit.dart';
import 'package:orbit/application/backup/backup_export_performer/backup_export_performer_cubit.dart';
import 'package:orbit/application/backup/backup_files.dart';
import 'package:orbit/application/backup/backup_import_performer/backup_import_performer_cubit.dart';
import 'package:orbit/application/backup/backup_status_watcher/backup_status_watcher_cubit.dart';
import 'package:orbit/application/data/data_reset_performer/data_reset_performer_cubit.dart';
import 'package:orbit/application/developer/sample_data_performer_cubit.dart';
import 'package:orbit/application/insights/insights_watcher/insights_watcher_cubit.dart';
import 'package:orbit/application/insights/person_insights_watcher/person_insights_watcher_cubit.dart';
import 'package:orbit/application/interactions/interaction_form_holder/interaction_form_holder_cubit.dart';
import 'package:orbit/application/interactions/interaction_performer/interaction_performer_cubit.dart';
import 'package:orbit/application/interactions/people_picker_watcher/people_picker_watcher_cubit.dart';
import 'package:orbit/application/interactions/person_interactions_watcher/person_interactions_watcher_cubit.dart';
import 'package:orbit/application/map/map_layout_runner.dart';
import 'package:orbit/application/map/map_legend_holder/map_legend_holder_cubit.dart';
import 'package:orbit/application/map/map_watcher/map_watcher_cubit.dart';
import 'package:orbit/application/mood_widget/mood_widget.dart';
import 'package:orbit/application/mood_widget/widget_nudges.dart';
import 'package:orbit/application/mood_widget/widget_setup.dart';
import 'package:orbit/application/mood_widget/widget_setup_holder/widget_setup_holder_cubit.dart';
import 'package:orbit/application/moods/mood_form_holder/mood_form_holder_cubit.dart';
import 'package:orbit/application/moods/mood_performer/mood_performer_cubit.dart';
import 'package:orbit/application/moods/mood_tags_watcher/mood_tags_watcher_cubit.dart';
import 'package:orbit/application/moods/quick_mood_performer/quick_mood_performer_cubit.dart';
import 'package:orbit/application/people/people_watcher/people_watcher_cubit.dart';
import 'package:orbit/application/people/person_form_holder/person_form_holder_cubit.dart';
import 'package:orbit/application/people/person_performer/person_performer_cubit.dart';
import 'package:orbit/application/people/person_photos_watcher/person_photos_watcher_cubit.dart';
import 'package:orbit/application/people/person_relations_watcher/person_relations_watcher_cubit.dart';
import 'package:orbit/application/people/person_watcher/person_watcher_cubit.dart';
import 'package:orbit/application/people/photo_picker.dart';
import 'package:orbit/application/people/relation_form_holder/relation_form_holder_cubit.dart';
import 'package:orbit/application/people/relation_performer/relation_performer_cubit.dart';
import 'package:orbit/application/plans/interaction_plan_watcher/interaction_plan_watcher_cubit.dart';
import 'package:orbit/application/plans/open_plans_watcher/open_plans_watcher_cubit.dart';
import 'package:orbit/application/plans/person_plans_watcher/person_plans_watcher_cubit.dart';
import 'package:orbit/application/plans/plan_form_holder/plan_form_holder_cubit.dart';
import 'package:orbit/application/plans/plan_performer/plan_performer_cubit.dart';
import 'package:orbit/application/reminders/reminder_notifications.dart';
import 'package:orbit/application/reminders/reminder_nudges.dart';
import 'package:orbit/application/reminders/reminder_scheduler.dart';
import 'package:orbit/application/reminders/reminder_settings_holder/reminder_settings_holder_cubit.dart';
import 'package:orbit/application/sync/pairing_holder/pairing_holder_cubit.dart';
import 'package:orbit/application/sync/sync_device.dart';
import 'package:orbit/application/sync/sync_discovery.dart';
import 'package:orbit/application/sync/sync_host_runner.dart';
import 'package:orbit/application/sync/sync_peers_watcher/sync_peers_watcher_cubit.dart';
import 'package:orbit/application/sync/sync_performer/sync_performer_cubit.dart';
import 'package:orbit/application/sync/sync_preference_holder/sync_preference_holder_cubit.dart';
import 'package:orbit/application/tags/tag_list_holder/tag_list_holder_cubit.dart';
import 'package:orbit/application/tags/tags_watcher/tags_watcher_cubit.dart';
import 'package:orbit/application/today/day_watcher/day_watcher_cubit.dart';
import 'package:orbit/application/welcome/welcome_performer/welcome_performer_cubit.dart';
import 'package:orbit/application/welcome/welcome_setup_holder/welcome_setup_holder_cubit.dart';
import 'package:orbit/presentation/app/app.dart';
import 'package:orbit/presentation/core/router/app_router.dart';
import 'package:orbit/presentation/core/ui/prompt_queue.dart';
import 'package:orbit_core/orbit_core.dart';
import 'package:orbit_core/src/infrastructure/insights/insight_data_repository_impl.dart';
import 'package:orbit_core/testing.dart';

import 'fake_backup_files.dart';
import 'fake_mood_widget.dart';
import 'fake_photo_picker.dart';
import 'fake_reminder_notifications.dart';
import 'fake_sync_device.dart';
import 'fake_sync_discovery.dart';
import 'fake_widget_setup.dart';

/// Registers test doubles in GetIt and pumps the whole app.
Future<void> pumpOrbitApp(
  WidgetTester tester, {
  FakeClock? clock,
  FakeSettingsRepository? settings,
  FakeTagRepository? tags,
  FakeMoodRepository? moods,
  FakePersonRepository? people,
  FakeInteractionRepository? interactions,
  FakeRelationRepository? relations,
  FakePlanRepository? plans,
  FakeDataResetRepository? dataReset,
  FakeBackupRepository? backup,
  FakeBackupFiles? backupFiles,
  FakePhotoPicker? photoPicker,
  FakeSyncRepository? sync,
  FakeSyncHost? syncHost,
  FakeSyncClient? syncClient,
  FakeSyncDiscovery? syncDiscovery,
  FakeMoodWidget? moodWidget,

  /// Placed already by default, so tests aren't met by the suggestion.
  FakeWidgetSetup? widgetSetup,
  FakeDataRefresher? dataRefresher,

  /// Unsupported by default, as on Windows, so tests with many moods
  /// aren't met by the reminders suggestion.
  FakeReminderNotifications? reminderNotifications,

  /// Which side of sync this device plays; a phone unless said.
  SyncRole syncRole = SyncRole.client,
  Size size = const Size(400, 800),

  /// Starts with the welcome on top, as on first launch.
  bool showWelcome = false,
}) async {
  final getIt = GetIt.instance;
  await getIt.reset();
  // The image cache outlives a test: its photos would show up in the next.
  PaintingBinding.instance.imageCache
    ..clear()
    ..clearLiveImages();
  final tagRepository = tags ?? FakeTagRepository();
  final testClock = clock ?? FakeClock();
  final moodRepository = moods ?? FakeMoodRepository(tags: tagRepository);
  getIt
    ..registerSingleton<Clock>(testClock)
    ..registerSingleton<AppRouter>(AppRouter())
    ..registerSingleton<ISettingsRepository>(
      settings ?? FakeSettingsRepository(),
    )
    ..registerSingleton<ITagRepository>(tagRepository)
    ..registerSingleton<IMoodRepository>(moodRepository)
    ..registerSingleton<IPersonRepository>(
      people ?? FakePersonRepository(tags: tagRepository, clock: testClock),
    )
    ..registerSingleton<IInteractionRepository>(
      interactions ??
          FakeInteractionRepository(tags: tagRepository, moods: moodRepository),
    )
    ..registerSingleton<IRelationRepository>(
      relations ?? FakeRelationRepository(tags: tagRepository),
    )
    ..registerSingleton<IPlanRepository>(
      plans ?? FakePlanRepository(clock: testClock),
    )
    ..registerSingleton<IDataResetRepository>(
      dataReset ?? FakeDataResetRepository(),
    )
    ..registerSingleton<IBackupRepository>(
      backup ?? FakeBackupRepository(clock: testClock),
    )
    ..registerSingleton<BackupFiles>(backupFiles ?? FakeBackupFiles())
    ..registerSingleton<PhotoPicker>(photoPicker ?? FakePhotoPicker())
    ..registerSingleton<ISyncRepository>(sync ?? FakeSyncRepository())
    ..registerSingleton<ISyncHost>(syncHost ?? FakeSyncHost())
    ..registerSingleton<ISyncClient>(syncClient ?? FakeSyncClient())
    ..registerSingleton<SyncDevice>(FakeSyncDevice(syncRole))
    ..registerSingleton<MoodWidget>(moodWidget ?? FakeMoodWidget())
    ..registerSingleton<WidgetSetup>(
      widgetSetup ?? FakeWidgetSetup(onHomeScreen: true),
    )
    ..registerLazySingleton<PromptQueue>(PromptQueue.new)
    ..registerSingleton<ReminderNotifications>(
      reminderNotifications ?? FakeReminderNotifications(isSupported: false),
    )
    ..registerLazySingleton<ReminderScheduler>(
      () => ReminderScheduler(
        getIt<ISettingsRepository>(),
        getIt<IMoodRepository>(),
        getIt<ReminderNotifications>(),
        getIt<Clock>(),
      ),
    )
    ..registerFactory<ReminderNudges>(
      () => ReminderNudges(
        getIt<ISettingsRepository>(),
        getIt<ReminderNotifications>(),
        getIt<ReminderScheduler>(),
      ),
    )
    ..registerFactory<ReminderSettingsHolderCubit>(
      () => ReminderSettingsHolderCubit(
        getIt<ISettingsRepository>(),
        getIt<ReminderNotifications>(),
        getIt<ReminderScheduler>(),
        getIt<WidgetSetup>(),
      ),
    )
    ..registerFactory<WidgetNudges>(
      () => WidgetNudges(
        getIt<ISettingsRepository>(),
        getIt<MoodWidget>(),
        getIt<WidgetSetup>(),
        getIt<Clock>(),
      ),
    )
    ..registerFactory<WidgetSetupHolderCubit>(
      () => WidgetSetupHolderCubit(
        getIt<MoodWidget>(),
        getIt<WidgetSetup>(),
        getIt<WidgetNudges>(),
      ),
    )
    ..registerSingleton<IDataRefresher>(dataRefresher ?? FakeDataRefresher())
    ..registerSingleton<SyncDiscovery>(syncDiscovery ?? FakeSyncDiscovery())
    ..registerSingleton<DeviceIdentity>(
      DeviceIdentity(syncRole == SyncRole.host ? 'pc' : 'phone'),
    )
    ..registerLazySingleton<SyncHostRunner>(
      () => SyncHostRunner(
        getIt<ISyncHost>(),
        getIt<ISyncRepository>(),
        getIt<SyncDiscovery>(),
        getIt<SyncDevice>(),
        getIt<DeviceIdentity>(),
      ),
    )
    ..registerFactory<SyncPeersWatcherCubit>(
      () =>
          SyncPeersWatcherCubit(getIt<ISyncRepository>(), getIt<SyncDevice>()),
    )
    ..registerFactory<SyncPerformerCubit>(
      () => SyncPerformerCubit(
        getIt<ISyncClient>(),
        getIt<ISyncRepository>(),
        getIt<SyncDevice>(),
        getIt<SyncDiscovery>(),
      ),
    )
    ..registerFactory<SyncPreferenceHolderCubit>(
      () => SyncPreferenceHolderCubit(getIt<ISettingsRepository>()),
    )
    ..registerFactory<PairingHolderCubit>(
      () => PairingHolderCubit(
        getIt<ISyncHost>(),
        getIt<SyncDevice>(),
        getIt<Clock>(),
      ),
    )
    ..registerFactory<BackupExportPerformerCubit>(
      () => BackupExportPerformerCubit(
        getIt<IBackupRepository>(),
        getIt<BackupFiles>(),
        getIt<Clock>(),
      ),
    )
    ..registerFactory<BackupStatusWatcherCubit>(
      () =>
          BackupStatusWatcherCubit(getIt<IBackupRepository>(), getIt<Clock>()),
    )
    ..registerFactory<WelcomePerformerCubit>(
      () => WelcomePerformerCubit(getIt<ISettingsRepository>()),
    )
    ..registerFactory<WelcomeSetupHolderCubit>(
      () => WelcomeSetupHolderCubit(
        getIt<MoodWidget>(),
        getIt<ReminderNotifications>(),
        getIt<WidgetSetup>(),
        getIt<WidgetNudges>(),
        getIt<ReminderNudges>(),
      ),
    )
    ..registerFactory<DataResetPerformerCubit>(
      () => DataResetPerformerCubit(getIt<IDataResetRepository>()),
    )
    ..registerFactory<BackupImportPerformerCubit>(
      () => BackupImportPerformerCubit(
        getIt<IBackupRepository>(),
        getIt<BackupFiles>(),
      ),
    )
    // The real loader: it only joins the (fake) repositories above.
    ..registerLazySingleton<IInsightDataRepository>(
      () => InsightDataRepositoryImpl(
        getIt<IMoodRepository>(),
        getIt<IInteractionRepository>(),
        getIt<IPersonRepository>(),
        getIt<IPlanRepository>(),
      ),
    )
    ..registerLazySingleton<AppearanceHolderCubit>(
      () => AppearanceHolderCubit(getIt<ISettingsRepository>()),
    )
    ..registerFactory<DayWatcherCubit>(
      () => DayWatcherCubit(
        getIt<IMoodRepository>(),
        getIt<IInteractionRepository>(),
        getIt<IPersonRepository>(),
        getIt<Clock>(),
      ),
    )
    ..registerFactory<InteractionFormHolderCubit>(
      () => InteractionFormHolderCubit(
        getIt<IPersonRepository>(),
        getIt<ITagRepository>(),
        getIt<IMoodRepository>(),
        getIt<Clock>(),
      ),
    )
    ..registerFactory<InteractionPerformerCubit>(
      () => InteractionPerformerCubit(getIt<IInteractionRepository>()),
    )
    ..registerFactory<PeoplePickerWatcherCubit>(
      () => PeoplePickerWatcherCubit(
        getIt<IPersonRepository>(),
        getIt<IInteractionRepository>(),
      ),
    )
    ..registerFactory<PersonInteractionsWatcherCubit>(
      () => PersonInteractionsWatcherCubit(
        getIt<IInteractionRepository>(),
        getIt<IPersonRepository>(),
      ),
    )
    ..registerFactory<PersonInsightsWatcherCubit>(
      () => PersonInsightsWatcherCubit(
        getIt<IInsightDataRepository>(),
        getIt<Clock>(),
      ),
    )
    ..registerFactory<PersonRelationsWatcherCubit>(
      () => PersonRelationsWatcherCubit(
        getIt<IRelationRepository>(),
        getIt<IPersonRepository>(),
      ),
    )
    ..registerFactory<RelationFormHolderCubit>(
      () => RelationFormHolderCubit(getIt<IPersonRepository>()),
    )
    ..registerFactory<RelationPerformerCubit>(
      () => RelationPerformerCubit(
        getIt<IRelationRepository>(),
        getIt<ITagRepository>(),
      ),
    )
    ..registerFactory<InteractionPlanWatcherCubit>(
      () => InteractionPlanWatcherCubit(getIt<IPlanRepository>()),
    )
    ..registerFactory<OpenPlansWatcherCubit>(
      () => OpenPlansWatcherCubit(
        getIt<IPlanRepository>(),
        getIt<IPersonRepository>(),
      ),
    )
    ..registerFactory<PersonPlansWatcherCubit>(
      () => PersonPlansWatcherCubit(getIt<IPlanRepository>()),
    )
    ..registerFactory<PlanFormHolderCubit>(
      () => PlanFormHolderCubit(getIt<IPersonRepository>(), getIt<Clock>()),
    )
    ..registerFactory<PlanPerformerCubit>(
      () => PlanPerformerCubit(getIt<IPlanRepository>()),
    )
    ..registerFactory<InsightsWatcherCubit>(
      () =>
          InsightsWatcherCubit(getIt<IInsightDataRepository>(), getIt<Clock>()),
    )
    ..registerSingleton<MapLayoutRunner>(const InlineMapLayoutRunner())
    ..registerFactory<MapLegendHolderCubit>(
      () => MapLegendHolderCubit(getIt<ISettingsRepository>()),
    )
    ..registerFactory<MapWatcherCubit>(
      () => MapWatcherCubit(
        getIt<IInsightDataRepository>(),
        getIt<IRelationRepository>(),
        getIt<MapLayoutRunner>(),
        getIt<Clock>(),
      ),
    )
    ..registerFactory<MoodFormHolderCubit>(
      () => MoodFormHolderCubit(getIt<ITagRepository>(), getIt<Clock>()),
    )
    ..registerFactory<MoodPerformerCubit>(
      () => MoodPerformerCubit(getIt<IMoodRepository>()),
    )
    ..registerFactory<QuickMoodPerformerCubit>(
      () => QuickMoodPerformerCubit(getIt<IMoodRepository>(), getIt<Clock>()),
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
    ..registerFactory<PersonPhotosWatcherCubit>(
      () => PersonPhotosWatcherCubit(getIt<IPersonRepository>()),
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
    ..registerFactory<TagsWatcherCubit>(
      () => TagsWatcherCubit(getIt<ITagRepository>()),
    )
    ..registerFactory<TagListHolderCubit>(
      () => TagListHolderCubit(getIt<ITagRepository>()),
    )
    ..registerFactory<SampleDataPerformerCubit>(
      () => SampleDataPerformerCubit(
        getIt<IMoodRepository>(),
        getIt<IPersonRepository>(),
        getIt<IInteractionRepository>(),
        getIt<IRelationRepository>(),
        getIt<IPlanRepository>(),
        getIt<IDataResetRepository>(),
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
  await tester.pumpWidget(OrbitApp(showWelcome: showWelcome));
  await tester.pumpAndSettle();
}

/// Lays the map out on the test's own thread: widget tests run in fake
/// time, where a real isolate's answer would never arrive.
class InlineMapLayoutRunner extends MapLayoutRunner {
  const InlineMapLayoutRunner();

  @override
  Future<MapLayout> run(PeopleMap map) async => MapLayout.of(map);
}
