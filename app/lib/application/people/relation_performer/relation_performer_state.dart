part of 'relation_performer_cubit.dart';

@freezed
sealed class RelationPerformerState with _$RelationPerformerState {
  const factory RelationPerformerState.initial() = _Initial;
  const factory RelationPerformerState.inProgress() = _InProgress;
  const factory RelationPerformerState.saved({required Relation relation}) =
      _Saved;
  const factory RelationPerformerState.deleted() = _Deleted;
  const factory RelationPerformerState.failure({required String message}) =
      _Failure;
}
