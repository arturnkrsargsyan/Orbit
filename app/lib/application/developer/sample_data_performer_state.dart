part of 'sample_data_performer_cubit.dart';

@freezed
sealed class SampleDataPerformerState with _$SampleDataPerformerState {
  const factory SampleDataPerformerState.initial() = _Initial;
  const factory SampleDataPerformerState.inProgress() = _InProgress;
  const factory SampleDataPerformerState.success({required int moodsAdded}) =
      _Success;
}
