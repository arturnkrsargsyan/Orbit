part of 'data_reset_performer_cubit.dart';

@freezed
sealed class DataResetPerformerState with _$DataResetPerformerState {
  const factory DataResetPerformerState.initial() = _Initial;
  const factory DataResetPerformerState.inProgress() = _InProgress;

  /// Everything logged was deleted.
  const factory DataResetPerformerState.cleared() = _Cleared;

  const factory DataResetPerformerState.failure() = _Failure;
}
