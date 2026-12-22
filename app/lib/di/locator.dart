import 'package:get_it/get_it.dart';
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
import 'package:orbit/application/map/map_legend_holder/map_legend_holder_cubit.dart';
import 'package:orbit/application/map/map_watcher/map_watcher_cubit.dart';
import 'package:orbit/application/mood_widget/mood_widget.dart';
import 'package:orbit/application/mood_widget/mood_widget_mirror.dart';
import 'package:orbit/application/mood_widget/widget_mood_saver.dart';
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
import 'package:orbit/application/sync/sync_host_runner.dart';
import 'package:orbit/application/sync/sync_peers_watcher/sync_peers_watcher_cubit.dart';
import 'package:orbit/application/sync/sync_performer/sync_performer_cubit.dart';
import 'package:orbit/application/sync/sync_preference_holder/sync_preference_holder_cubit.dart';
import 'package:orbit/application/tags/tag_list_holder/tag_list_holder_cubit.dart';
import 'package:orbit/application/tags/tags_watcher/tags_watcher_cubit.dart';
import 'package:orbit/application/today/day_watcher/day_watcher_cubit.dart';
import 'package:orbit/application/welcome/welcome_performer/welcome_performer_cubit.dart';
import 'package:orbit/application/welcome/welcome_setup_holder/welcome_setup_holder_cubit.dart';
import 'package:orbit/presentation/core/router/app_router.dart';
import 'package:orbit/presentation/core/ui/prompt_queue.dart';
import 'package:orbit_core/orbit_core.dart';

/// Typed access to registered dependencies.
abstract final class Locator {
  static final GetIt _getIt = GetIt.I;

  // Core services
  static Clock get clock => _getIt<Clock>();
  static BackupFiles get backupFiles => _getIt<BackupFiles>();
  static PhotoPicker get photoPicker => _getIt<PhotoPicker>();
  static ISettingsRepository get settings => _getIt<ISettingsRepository>();

  // Navigation
  static AppRouter get appRouter => _getIt<AppRouter>();

  // Cubits
  static AppearanceHolderCubit get appearanceHolderCubit =>
      _getIt<AppearanceHolderCubit>();

  // A new instance on every call: the screen or sheet that provides one
  // also closes it.
  static DayWatcherCubit get dayWatcherCubit => _getIt<DayWatcherCubit>();
  static InteractionFormHolderCubit get interactionFormHolderCubit =>
      _getIt<InteractionFormHolderCubit>();
  static InteractionPerformerCubit get interactionPerformerCubit =>
      _getIt<InteractionPerformerCubit>();
  static PeoplePickerWatcherCubit get peoplePickerWatcherCubit =>
      _getIt<PeoplePickerWatcherCubit>();
  static PersonInteractionsWatcherCubit get personInteractionsWatcherCubit =>
      _getIt<PersonInteractionsWatcherCubit>();
  static PersonInsightsWatcherCubit get personInsightsWatcherCubit =>
      _getIt<PersonInsightsWatcherCubit>();
  static PersonRelationsWatcherCubit get personRelationsWatcherCubit =>
      _getIt<PersonRelationsWatcherCubit>();
  static RelationFormHolderCubit get relationFormHolderCubit =>
      _getIt<RelationFormHolderCubit>();
  static RelationPerformerCubit get relationPerformerCubit =>
      _getIt<RelationPerformerCubit>();
  static InteractionPlanWatcherCubit get interactionPlanWatcherCubit =>
      _getIt<InteractionPlanWatcherCubit>();
  static OpenPlansWatcherCubit get openPlansWatcherCubit =>
      _getIt<OpenPlansWatcherCubit>();
  static PersonPlansWatcherCubit get personPlansWatcherCubit =>
      _getIt<PersonPlansWatcherCubit>();
  static PlanFormHolderCubit get planFormHolderCubit =>
      _getIt<PlanFormHolderCubit>();
  static PlanPerformerCubit get planPerformerCubit =>
      _getIt<PlanPerformerCubit>();
  static InsightsWatcherCubit get insightsWatcherCubit =>
      _getIt<InsightsWatcherCubit>();
  static MapLegendHolderCubit get mapLegendHolderCubit =>
      _getIt<MapLegendHolderCubit>();
  static MapWatcherCubit get mapWatcherCubit => _getIt<MapWatcherCubit>();
  static MoodFormHolderCubit get moodFormHolderCubit =>
      _getIt<MoodFormHolderCubit>();
  static MoodPerformerCubit get moodPerformerCubit =>
      _getIt<MoodPerformerCubit>();
  static QuickMoodPerformerCubit get quickMoodPerformerCubit =>
      _getIt<QuickMoodPerformerCubit>();
  static MoodTagsWatcherCubit get moodTagsWatcherCubit =>
      _getIt<MoodTagsWatcherCubit>();
  static PeopleWatcherCubit get peopleWatcherCubit =>
      _getIt<PeopleWatcherCubit>();
  static PersonWatcherCubit get personWatcherCubit =>
      _getIt<PersonWatcherCubit>();
  static PersonPhotosWatcherCubit get personPhotosWatcherCubit =>
      _getIt<PersonPhotosWatcherCubit>();
  static PersonFormHolderCubit get personFormHolderCubit =>
      _getIt<PersonFormHolderCubit>();
  static PersonPerformerCubit get personPerformerCubit =>
      _getIt<PersonPerformerCubit>();
  static TagsWatcherCubit get tagsWatcherCubit => _getIt<TagsWatcherCubit>();
  static TagListHolderCubit get tagListHolderCubit =>
      _getIt<TagListHolderCubit>();
  static BackupExportPerformerCubit get backupExportPerformerCubit =>
      _getIt<BackupExportPerformerCubit>();
  static BackupImportPerformerCubit get backupImportPerformerCubit =>
      _getIt<BackupImportPerformerCubit>();
  static BackupStatusWatcherCubit get backupStatusWatcherCubit =>
      _getIt<BackupStatusWatcherCubit>();
  static DataResetPerformerCubit get dataResetPerformerCubit =>
      _getIt<DataResetPerformerCubit>();
  static WelcomePerformerCubit get welcomePerformerCubit =>
      _getIt<WelcomePerformerCubit>();
  static WelcomeSetupHolderCubit get welcomeSetupHolderCubit =>
      _getIt<WelcomeSetupHolderCubit>();
  static SyncDevice get syncDevice => _getIt<SyncDevice>();
  static MoodWidget get moodWidget => _getIt<MoodWidget>();
  static IMoodRepository get moods => _getIt<IMoodRepository>();
  static WidgetSetup get widgetSetup => _getIt<WidgetSetup>();
  static WidgetNudges get widgetNudges => _getIt<WidgetNudges>();
  static WidgetSetupHolderCubit get widgetSetupHolderCubit =>
      _getIt<WidgetSetupHolderCubit>();
  static PromptQueue get promptQueue => _getIt<PromptQueue>();
  static MoodWidgetMirror get moodWidgetMirror => _getIt<MoodWidgetMirror>();
  static WidgetMoodSaver get widgetMoodSaver => _getIt<WidgetMoodSaver>();
  static ReminderNotifications get reminderNotifications =>
      _getIt<ReminderNotifications>();
  static ReminderScheduler get reminderScheduler => _getIt<ReminderScheduler>();
  static ReminderNudges get reminderNudges => _getIt<ReminderNudges>();
  static ReminderSettingsHolderCubit get reminderSettingsHolderCubit =>
      _getIt<ReminderSettingsHolderCubit>();
  static IDataRefresher get dataRefresher => _getIt<IDataRefresher>();
  static ISyncRepository get syncRepository => _getIt<ISyncRepository>();
  static SyncPreferenceHolderCubit get syncPreferenceHolderCubit =>
      _getIt<SyncPreferenceHolderCubit>();
  static SyncHostRunner get syncHostRunner => _getIt<SyncHostRunner>();
  static ISyncHost get syncHost => _getIt<ISyncHost>();
  static SyncPeersWatcherCubit get syncPeersWatcherCubit =>
      _getIt<SyncPeersWatcherCubit>();
  static SyncPerformerCubit get syncPerformerCubit =>
      _getIt<SyncPerformerCubit>();
  static PairingHolderCubit get pairingHolderCubit =>
      _getIt<PairingHolderCubit>();
  static SampleDataPerformerCubit get sampleDataPerformerCubit =>
      _getIt<SampleDataPerformerCubit>();
}
