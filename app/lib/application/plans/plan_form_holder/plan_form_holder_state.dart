part of 'plan_form_holder_cubit.dart';

@freezed
abstract class PlanFormHolderState with _$PlanFormHolderState {
  const factory PlanFormHolderState({
    String? editingId,
    @Default('') String title,
    @Default('') String note,
    @Default(<String>{}) Set<String> personIds,
    @Default(PlanWhen.someday) PlanWhen when,
  }) = _PlanFormHolderState;

  const PlanFormHolderState._();

  bool get isEditing => editingId != null;

  bool get canSave => title.trim().isNotEmpty && personIds.isNotEmpty;

  PlanInput toInput() => PlanInput(
    title: title.trim(),
    note: note.trim().isEmpty ? null : note.trim(),
    personIds: personIds,
    when: when,
  );
}
