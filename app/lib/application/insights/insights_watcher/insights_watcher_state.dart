part of 'insights_watcher_cubit.dart';

enum InsightsStatus { inProgress, success, failure }

@freezed
abstract class InsightsWatcherState with _$InsightsWatcherState {
  const factory InsightsWatcherState({
    @Default(InsightsStatus.inProgress) InsightsStatus status,

    /// The snapshot the report was built from: names and closeness come
    /// from here.
    InsightData? data,
    InsightReport? report,
    @Default(InsightThresholds.neverLoggedMinCloseness)
    int neverLoggedMinCloseness,
  }) = _InsightsWatcherState;
}
