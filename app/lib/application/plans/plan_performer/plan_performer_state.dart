part of 'plan_performer_cubit.dart';

@freezed
sealed class PlanPerformerState with _$PlanPerformerState {
  const factory PlanPerformerState.initial() = _Initial;
  const factory PlanPerformerState.inProgress() = _InProgress;
  const factory PlanPerformerState.saved({required Plan plan}) = _Saved;

  /// Done, didn't happen, or reopened: the screen may offer "Log it?".
  const factory PlanPerformerState.statusChanged({required Plan plan}) =
      _StatusChanged;
  const factory PlanPerformerState.deleted() = _Deleted;
  const factory PlanPerformerState.failure({required String message}) =
      _Failure;
}
