part of 'relation_form_holder_cubit.dart';

@freezed
abstract class RelationFormHolderState with _$RelationFormHolderState {
  const factory RelationFormHolderState({
    /// Whose profile the sheet was opened on: always one side.
    required String personId,

    /// Set when editing an existing connection.
    String? editingId,

    /// The person on the other side, once picked.
    String? otherId,

    /// Whether [personId] is the sentence's subject: "[person] is
    /// [other]'s label" rather than "[other] is [person]'s label".
    @Default(true) bool personIsSubject,
    @Default('') String label,
    @Default('') String note,
  }) = _RelationFormHolderState;

  const RelationFormHolderState._();

  bool get isEditing => editingId != null;

  String? get fromPersonId => personIsSubject ? personId : otherId;

  String? get toPersonId => personIsSubject ? otherId : personId;

  bool get canSave =>
      otherId != null &&
      otherId != personId &&
      TagLabel.normalise(label).isNotEmpty;
}
