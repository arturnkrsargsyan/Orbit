import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:orbit_core/src/domain/plans/plan_status.dart';
import 'package:orbit_core/src/domain/plans/plan_when.dart';

part 'plan.freezed.dart';

/// Something you mean to do with people: "invite him for dinner in March",
/// "birthday surprise" (vault: Plans).
@freezed
abstract class Plan with _$Plan {
  const factory Plan({
    required String id,
    required String title,
    required PlanWhen when,
    required PlanStatus status,
    required Set<String> personIds,
    required DateTime createdAt,
    String? note,

    /// When it was marked done or as didn't happen; null while open.
    DateTime? endedAt,

    /// The interaction logged for it when done, while that still exists.
    String? interactionId,
  }) = _Plan;

  const Plan._();

  bool get isOpen => status == PlanStatus.open;
}

/// What the plan sheet edits. Status, its time and the linked interaction
/// change through their own repository calls.
@freezed
abstract class PlanInput with _$PlanInput {
  const factory PlanInput({
    required String title,
    required Set<String> personIds,
    @Default(PlanWhen.someday) PlanWhen when,
    String? note,
  }) = _PlanInput;
}
