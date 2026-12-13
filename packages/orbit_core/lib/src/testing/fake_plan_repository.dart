import 'dart:async';

import 'package:fpdart/fpdart.dart';
import 'package:orbit_core/src/domain/core/failure.dart';
import 'package:orbit_core/src/domain/core/result.dart';
import 'package:orbit_core/src/domain/plans/i_plan_repository.dart';
import 'package:orbit_core/src/domain/plans/plan.dart';
import 'package:orbit_core/src/domain/plans/plan_status.dart';
import 'package:orbit_core/src/testing/fake_clock.dart';
import 'package:orbit_core/src/testing/fake_watch.dart';

/// An in-memory [IPlanRepository] with the real one's rules: a title,
/// someone, and only a done plan links an interaction. It doesn't know
/// people or interactions, so it can't check those exist.
class FakePlanRepository implements IPlanRepository {
  FakePlanRepository({FakeClock? clock, List<Plan> plans = const []})
    : _clock = clock ?? FakeClock(),
      _plans = [...plans];

  final FakeClock _clock;
  final List<Plan> _plans;
  final _changes = StreamController<void>.broadcast();
  var _nextId = 1;

  /// When set, the next write fails with it (and clears it).
  Failure? failNextWrite;

  /// When set, every watch emits it instead of data.
  Failure? failWatch;

  List<Plan> get plans => List.unmodifiable(_plans);

  @override
  Stream<Result<List<Plan>>> watchForPerson(String personId) => fakeWatch(
    _changes.stream,
    () => [
      for (final plan in _plans)
        if (plan.personIds.contains(personId)) plan,
    ],
    failure: () => failWatch,
  );

  @override
  Stream<Result<List<Plan>>> watchOpen() => fakeWatch(
    _changes.stream,
    () => [
      for (final plan in _plans)
        if (plan.isOpen) plan,
    ],
    failure: () => failWatch,
  );

  @override
  Stream<Result<List<Plan>>> watchAll() =>
      fakeWatch(_changes.stream, () => [..._plans], failure: () => failWatch);

  @override
  Stream<Result<Plan?>> watchForInteraction(String interactionId) => fakeWatch(
    _changes.stream,
    () => _plans.where((p) => p.interactionId == interactionId).firstOrNull,
    failure: () => failWatch,
  );

  @override
  FutureResult<Plan> create(PlanInput input) async {
    final failure = _takeFailure() ?? _check(input);
    if (failure != null) return Left(failure);
    final plan = Plan(
      id: 'plan-${_nextId++}',
      title: input.title.trim(),
      note: _clean(input.note),
      when: input.when,
      status: PlanStatus.open,
      personIds: input.personIds,
      createdAt: _clock.nowUtc(),
    );
    _plans.add(plan);
    _changes.add(null);
    return Right(plan);
  }

  @override
  FutureResult<Plan> update(String id, PlanInput input) async {
    final failure = _takeFailure() ?? _check(input);
    if (failure != null) return Left(failure);
    return _change(
      id,
      (plan) => plan.copyWith(
        title: input.title.trim(),
        note: _clean(input.note),
        when: input.when,
        personIds: input.personIds,
      ),
    );
  }

  @override
  FutureResult<Plan> setStatus(String id, PlanStatus status) async {
    final failure = _takeFailure();
    if (failure != null) return Left(failure);
    return _change(
      id,
      (plan) => plan.copyWith(
        status: status,
        endedAt: status == PlanStatus.open ? null : _clock.nowUtc(),
        interactionId: status == PlanStatus.done ? plan.interactionId : null,
      ),
    );
  }

  @override
  FutureResult<Plan> linkInteraction(String id, String? interactionId) async {
    final failure = _takeFailure();
    if (failure != null) return Left(failure);
    final plan = _plans.where((p) => p.id == id).firstOrNull;
    if (interactionId != null && plan?.status != PlanStatus.done) {
      return const Left(
        ValidationFailure('Only a done plan can link an interaction'),
      );
    }
    return _change(id, (plan) => plan.copyWith(interactionId: interactionId));
  }

  @override
  FutureResult<Unit> delete(String id) async {
    final failure = _takeFailure();
    if (failure != null) return Left(failure);
    final before = _plans.length;
    _plans.removeWhere((p) => p.id == id);
    if (_plans.length == before) return Left(NotFoundFailure('No plan $id'));
    _changes.add(null);
    return const Right(unit);
  }

  Result<Plan> _change(String id, Plan Function(Plan) change) {
    final index = _plans.indexWhere((p) => p.id == id);
    if (index < 0) return Left(NotFoundFailure('No plan $id'));
    final changed = change(_plans[index]);
    _plans[index] = changed;
    _changes.add(null);
    return Right(changed);
  }

  static Failure? _check(PlanInput input) {
    if (input.title.trim().isEmpty) {
      return const ValidationFailure('A plan needs a title');
    }
    if (input.personIds.isEmpty) {
      return const ValidationFailure('A plan needs someone');
    }
    return null;
  }

  static String? _clean(String? text) {
    final trimmed = text?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }

  Failure? _takeFailure() {
    final failure = failNextWrite;
    failNextWrite = null;
    return failure;
  }

  Future<void> dispose() => _changes.close();
}
