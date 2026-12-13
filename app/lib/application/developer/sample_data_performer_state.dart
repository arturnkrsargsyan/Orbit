part of 'sample_data_performer_cubit.dart';

@freezed
sealed class SampleDataPerformerState with _$SampleDataPerformerState {
  const factory SampleDataPerformerState.initial() = _Initial;
  const factory SampleDataPerformerState.inProgress() = _InProgress;

  /// [count] items were added; [what] names them ("moods", "people").
  const factory SampleDataPerformerState.success({
    required int count,
    required String what,
  }) = _Success;

  /// Sample interactions need people to be with.
  const factory SampleDataPerformerState.needsPeople() = _NeedsPeople;
}
