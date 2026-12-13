import 'dart:developer';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:orbit/application/plans/plan_form_holder/plan_form_holder_cubit.dart';
import 'package:orbit_core/orbit_core.dart';

part 'plan_performer_cubit.freezed.dart';
part 'plan_performer_state.dart';

/// Saves plans and changes how they stand: done, didn't happen, moved,
/// deleted, or linked to the interaction logged for them.
@injectable
class PlanPerformerCubit extends Cubit<PlanPerformerState> {
  PlanPerformerCubit(this._plans) : super(const PlanPerformerState.initial());

  final IPlanRepository _plans;

  Future<void> save(PlanFormHolderState form) async {
    if (!form.canSave) return;
    final editingId = form.editingId;
    await _run(
      'save',
      () => editingId == null
          ? _plans.create(form.toInput())
          : _plans.update(editingId, form.toInput()),
      (plan) => PlanPerformerState.saved(plan: plan),
    );
  }

  /// Done, didn't happen, or open again.
  Future<void> setStatus(Plan plan, PlanStatus status) => _run(
    'save',
    () => _plans.setStatus(plan.id, status),
    (plan) => PlanPerformerState.statusChanged(plan: plan),
  );

  /// "Move date": the same plan at another time.
  Future<void> move(Plan plan, PlanWhen when) => _run(
    'save',
    () => _plans.update(
      plan.id,
      PlanInput(
        title: plan.title,
        note: plan.note,
        personIds: plan.personIds,
        when: when,
      ),
    ),
    (plan) => PlanPerformerState.saved(plan: plan),
  );

  Future<void> linkInteraction(Plan plan, String interactionId) => _run(
    'link',
    () => _plans.linkInteraction(plan.id, interactionId),
    (plan) => PlanPerformerState.saved(plan: plan),
  );

  Future<void> delete(Plan plan) => _run(
    'delete',
    () async => (await _plans.delete(plan.id)).map((_) => plan),
    (_) => const PlanPerformerState.deleted(),
  );

  Future<void> _run(
    String verb,
    FutureResult<Plan> Function() call,
    PlanPerformerState Function(Plan) done,
  ) async {
    if (state is _InProgress) return;
    emit(const PlanPerformerState.inProgress());
    final result = await call();
    if (isClosed) return;
    result.match((failure) {
      log('PlanPerformerCubit.$verb: ${failure.message}');
      emit(
        PlanPerformerState.failure(
          message: 'Couldn’t $verb. Please try again.',
        ),
      );
    }, (plan) => emit(done(plan)));
  }
}
