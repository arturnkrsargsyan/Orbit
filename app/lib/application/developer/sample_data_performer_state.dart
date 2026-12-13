part of 'sample_data_performer_cubit.dart';

@freezed
sealed class SampleDataPerformerState with _$SampleDataPerformerState {
  const factory SampleDataPerformerState.initial() = _Initial;
  const factory SampleDataPerformerState.inProgress() = _InProgress;

  /// Everything was replaced with sample data: "412 moods, 10 people…".
  const factory SampleDataPerformerState.generated({required String summary}) =
      _Generated;

  /// Everything logged was deleted.
  const factory SampleDataPerformerState.cleared() = _Cleared;

  const factory SampleDataPerformerState.failure() = _Failure;
}
