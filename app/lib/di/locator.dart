import 'package:get_it/get_it.dart';
import 'package:orbit/application/appearance/appearance_holder_cubit.dart';
import 'package:orbit/application/developer/sample_data_performer_cubit.dart';
import 'package:orbit/application/moods/day_moods_watcher/day_moods_watcher_cubit.dart';
import 'package:orbit/application/moods/mood_form_holder/mood_form_holder_cubit.dart';
import 'package:orbit/application/moods/mood_performer/mood_performer_cubit.dart';
import 'package:orbit/application/moods/mood_tags_watcher/mood_tags_watcher_cubit.dart';
import 'package:orbit/presentation/core/router/app_router.dart';
import 'package:orbit_core/orbit_core.dart';

/// Typed access to registered dependencies.
abstract final class Locator {
  static final GetIt _getIt = GetIt.I;

  // Core services
  static Clock get clock => _getIt<Clock>();

  // Navigation
  static AppRouter get appRouter => _getIt<AppRouter>();

  // Cubits
  static AppearanceHolderCubit get appearanceHolderCubit =>
      _getIt<AppearanceHolderCubit>();

  // A new instance on every call: the screen or sheet that provides one
  // also closes it.
  static DayMoodsWatcherCubit get dayMoodsWatcherCubit =>
      _getIt<DayMoodsWatcherCubit>();
  static MoodFormHolderCubit get moodFormHolderCubit =>
      _getIt<MoodFormHolderCubit>();
  static MoodPerformerCubit get moodPerformerCubit =>
      _getIt<MoodPerformerCubit>();
  static MoodTagsWatcherCubit get moodTagsWatcherCubit =>
      _getIt<MoodTagsWatcherCubit>();
  static SampleDataPerformerCubit get sampleDataPerformerCubit =>
      _getIt<SampleDataPerformerCubit>();
}
