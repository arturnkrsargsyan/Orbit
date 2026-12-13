import 'package:drift/drift.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:orbit_core/src/domain/core/result.dart';
import 'package:orbit_core/src/domain/plans/i_plan_repository.dart';
import 'package:orbit_core/src/domain/plans/plan.dart';
import 'package:orbit_core/src/domain/plans/plan_status.dart';
import 'package:orbit_core/src/infrastructure/core/guard.dart';
import 'package:orbit_core/src/infrastructure/core/text_cleaning.dart';
import 'package:orbit_core/src/infrastructure/database/database_watch.dart';
import 'package:orbit_core/src/infrastructure/database/link_writer.dart';
import 'package:orbit_core/src/infrastructure/database/orbit_database.dart';
import 'package:orbit_core/src/infrastructure/database/record_stamper.dart';
import 'package:orbit_core/src/infrastructure/plans/plan_mapper.dart';

@LazySingleton(as: IPlanRepository)
class PlanRepositoryImpl implements IPlanRepository {
  PlanRepositoryImpl(this._db, this._stamper) : _links = LinkWriter(_db);

  final OrbitDatabase _db;
  final RecordStamper _stamper;
  final LinkWriter _links;

  /// Interactions too: a plan only shows its link while the interaction
  /// exists, so deleting one changes the plan's view.
  Set<TableInfo<Table, Object?>> get _tables => {
    _db.plans,
    _db.planPeople,
    _db.interactions,
  };

  @override
  Stream<Result<List<Plan>>> watchForPerson(String personId) => _db.watchLoad(
    _tables,
    'load plans',
    () async {
      final p = _db.planPeople;
      final withPerson = _db.selectOnly(p)
        ..addColumns([p.planId])
        ..where(p.personId.equals(personId) & p.deletedAt.isNull());
      return _complete(
        await (_db.select(_db.plans)
              ..where((r) => r.deletedAt.isNull() & r.id.isInQuery(withPerson))
              ..orderBy([(r) => OrderingTerm.asc(r.createdAt)]))
            .get(),
      );
    },
  );

  @override
  Stream<Result<List<Plan>>> watchOpen() =>
      _db.watchLoad(_tables, 'load plans', () async {
        return _complete(
          await (_db.select(_db.plans)
                ..where(
                  (r) =>
                      r.deletedAt.isNull() &
                      r.status.equalsValue(PlanStatus.open),
                )
                ..orderBy([(r) => OrderingTerm.asc(r.createdAt)]))
              .get(),
        );
      });

  @override
  Stream<Result<List<Plan>>> watchAll() =>
      _db.watchLoad(_tables, 'load plans', () async {
        return _complete(
          await (_db.select(_db.plans)
                ..where((r) => r.deletedAt.isNull())
                ..orderBy([(r) => OrderingTerm.asc(r.createdAt)]))
              .get(),
        );
      });

  @override
  Stream<Result<Plan?>> watchForInteraction(String interactionId) =>
      _db.watchLoad(_tables, 'load the plan', () async {
        final rows =
            await (_db.select(_db.plans)
                  ..where(
                    (r) =>
                        r.deletedAt.isNull() &
                        r.interactionId.equals(interactionId),
                  )
                  ..limit(1))
                .get();
        final plans = await _complete(rows);
        return plans.firstOrNull?.interactionId == null ? null : plans.first;
      });

  @override
  FutureResult<Plan> create(PlanInput input) => guard(
    'save the plan',
    () => _db.transaction(() async {
      await _validate(input);
      final stamp = _stamper.forInsert();
      await _db.into(_db.plans).insert(PlanMapper.toInsert(input, stamp));
      await _links.setLinks(
        _db.planPeopleLinks,
        stamp.id,
        input.personIds,
        stamp.change,
      );
      return _load(stamp.id);
    }),
  );

  @override
  FutureResult<Plan> update(String id, PlanInput input) => guard(
    'save the plan',
    () => _db.transaction(() async {
      await _db.requireActive(_db.plans, id, 'plan');
      await _validate(input);
      final stamp = _stamper.forChange();
      await (_db.update(_db.plans)..where((r) => r.id.equals(id))).write(
        PlanMapper.toUpdate(input, stamp),
      );
      await _links.setLinks(_db.planPeopleLinks, id, input.personIds, stamp);
      return _load(id);
    }),
  );

  @override
  FutureResult<Plan> setStatus(String id, PlanStatus status) => guard(
    'save the plan',
    () => _db.transaction(() async {
      await _db.requireActive(_db.plans, id, 'plan');
      final stamp = _stamper.forChange();
      await (_db.update(_db.plans)..where((r) => r.id.equals(id))).write(
        PlansCompanion(
          status: Value(status),
          endedAt: Value(status == PlanStatus.open ? null : stamp.updatedAt),
          // Only a done plan has an interaction of its own.
          interactionId: status == PlanStatus.done
              ? const Value.absent()
              : const Value(null),
          updatedAt: Value(stamp.updatedAt),
          hlc: Value(stamp.hlc),
          deviceId: Value(stamp.deviceId),
        ),
      );
      return _load(id);
    }),
  );

  @override
  FutureResult<Plan> linkInteraction(String id, String? interactionId) => guard(
    'link the interaction',
    () => _db.transaction(() async {
      final plan = await _load(id);
      if (interactionId != null) {
        if (plan.status != PlanStatus.done) {
          invalid('Only a done plan can link an interaction');
        }
        await _db.requireActive(_db.interactions, interactionId, 'interaction');
      }
      final stamp = _stamper.forChange();
      await (_db.update(_db.plans)..where((r) => r.id.equals(id))).write(
        PlansCompanion(
          interactionId: Value(interactionId),
          updatedAt: Value(stamp.updatedAt),
          hlc: Value(stamp.hlc),
          deviceId: Value(stamp.deviceId),
        ),
      );
      return _load(id);
    }),
  );

  @override
  FutureResult<Unit> delete(String id) => guard(
    'delete the plan',
    () => _db.transaction(() async {
      await _db.requireActive(_db.plans, id, 'plan');
      final stamp = _stamper.forChange();
      await (_db.update(_db.plans)..where((r) => r.id.equals(id))).write(
        PlansCompanion(
          deletedAt: Value(stamp.updatedAt),
          updatedAt: Value(stamp.updatedAt),
          hlc: Value(stamp.hlc),
          deviceId: Value(stamp.deviceId),
        ),
      );
      await _links.deleteAllWhere(_db.planPeopleLinks, 'plan_id', id, stamp);
      return unit;
    }),
  );

  /// A title and at least one known person. The time is a [PlanWhen],
  /// already valid by construction.
  Future<void> _validate(PlanInput input) async {
    if (cleanText(input.title) == null) invalid('A plan needs a title');
    if (input.personIds.isEmpty) invalid('A plan needs someone');
    final found = await _db.activeIds(_db.people, input.personIds);
    if (found.length != input.personIds.length) invalid('Unknown person');
  }

  Future<Plan> _load(String id) async {
    final row = await (_db.select(
      _db.plans,
    )..where((r) => r.id.equals(id) & r.deletedAt.isNull())).getSingleOrNull();
    if (row == null) notFound('No plan $id');
    return (await _complete([row])).single;
  }

  /// Adds each plan's people and drops links to deleted interactions.
  Future<List<Plan>> _complete(List<PlanRow> rows) async {
    if (rows.isEmpty) return const [];
    final ids = [for (final row in rows) row.id];
    final p = _db.planPeople;
    final people = <String, Set<String>>{};
    for (final link in await (_db.select(
      p,
    )..where((l) => l.planId.isIn(ids) & l.deletedAt.isNull())).get()) {
      (people[link.planId] ??= {}).add(link.personId);
    }
    final liveInteractions = await _db.activeIds(_db.interactions, [
      for (final row in rows) ?row.interactionId,
    ]);
    return [
      for (final row in rows)
        PlanMapper.toDomain(
          row,
          personIds: people[row.id] ?? const {},
          interactionId: liveInteractions.contains(row.interactionId)
              ? row.interactionId
              : null,
        ),
    ];
  }
}
