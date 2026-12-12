part of 'day_moods_watcher_cubit.dart';

enum DayMoodsStatus { inProgress, success, failure }

/// One class rather than a union: the day is needed in every status, so the
/// header can show it while the moods load.
@freezed
abstract class DayMoodsWatcherState with _$DayMoodsWatcherState {
  const factory DayMoodsWatcherState({
    /// The day on screen.
    required LocalDate day,

    /// The device's local date right now.
    required LocalDate today,
    @Default(DayMoodsStatus.inProgress) DayMoodsStatus status,

    /// Oldest first.
    @Default(<MoodEntry>[]) List<MoodEntry> moods,

    /// Whether any mood was ever logged. Starts true, so a returning user
    /// never sees the first-day welcome flash.
    @Default(true) bool hasAnyMood,
  }) = _DayMoodsWatcherState;

  const DayMoodsWatcherState._();

  bool get isToday => day == today;
}
