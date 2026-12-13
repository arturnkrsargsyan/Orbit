import 'package:fpdart/fpdart.dart';
import 'package:orbit_core/src/domain/core/result.dart';
import 'package:orbit_core/src/domain/plans/plan.dart';
import 'package:orbit_core/src/domain/plans/plan_status.dart';

abstract interface class IPlanRepository {
  /// Every plan with [personId], any status, oldest first.
  Stream<Result<List<Plan>>> watchForPerson(String personId);

  /// Plans not yet done or let go, for "Coming up" and the Plans screen.
  Stream<Result<List<Plan>>> watchOpen();

  /// Every plan, open and ended. For insights (follow-through).
  Stream<Result<List<Plan>>> watchAll();

  /// The plan an interaction was logged for, if any.
  Stream<Result<Plan?>> watchForInteraction(String interactionId);

  FutureResult<Plan> create(PlanInput input);

  FutureResult<Plan> update(String id, PlanInput input);

  /// Done, didn't happen, or open again. Ending sets the end time; reopening
  /// clears it and the linked interaction.
  FutureResult<Plan> setStatus(String id, PlanStatus status);

  /// Links the interaction logged for a done plan; null unlinks.
  FutureResult<Plan> linkInteraction(String id, String? interactionId);

  FutureResult<Unit> delete(String id);
}
