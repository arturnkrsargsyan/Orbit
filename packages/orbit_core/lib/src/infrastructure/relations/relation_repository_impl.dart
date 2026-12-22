import 'package:drift/drift.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:orbit_core/src/domain/core/failure.dart';
import 'package:orbit_core/src/domain/core/result.dart';
import 'package:orbit_core/src/domain/relations/i_relation_repository.dart';
import 'package:orbit_core/src/domain/relations/relation.dart';
import 'package:orbit_core/src/domain/tags/tag_kind.dart';
import 'package:orbit_core/src/infrastructure/core/guard.dart';
import 'package:orbit_core/src/infrastructure/database/database_watch.dart';
import 'package:orbit_core/src/infrastructure/database/orbit_database.dart';
import 'package:orbit_core/src/infrastructure/database/record_stamper.dart';
import 'package:orbit_core/src/infrastructure/database/tag_loading.dart';
import 'package:orbit_core/src/infrastructure/relations/relation_mapper.dart';
import 'package:orbit_core/src/infrastructure/tags/tag_mapper.dart';

@LazySingleton(as: IRelationRepository)
class RelationRepositoryImpl implements IRelationRepository {
  RelationRepositoryImpl(this._db, this._stamper);

  final OrbitDatabase _db;
  final RecordStamper _stamper;

  Set<TableInfo<Table, Object?>> get _tables => {_db.relations, _db.tags};

  @override
  Stream<Result<List<Relation>>> watchForPerson(String personId) =>
      _db.watchLoad(_tables, 'load relations', () async {
        final rows =
            await (_db.select(_db.relations)
                  ..where(
                    (r) =>
                        r.deletedAt.isNull() &
                        (r.fromPersonId.equals(personId) |
                            r.toPersonId.equals(personId)),
                  )
                  ..orderBy([(r) => OrderingTerm.asc(r.createdAt)]))
                .get();
        return _withLabels(rows);
      });

  @override
  Stream<Result<List<Relation>>> watchAll() =>
      _db.watchLoad(_tables, 'load relations', () async {
        final rows =
            await (_db.select(_db.relations)
                  ..where((r) => r.deletedAt.isNull())
                  ..orderBy([(r) => OrderingTerm.asc(r.createdAt)]))
                .get();
        return _withLabels(rows);
      });

  @override
  FutureResult<Relation> create(RelationInput input) => guard(
    'save the relation',
    () => _db.transaction(() async {
      await _validate(input);
      final stamp = _stamper.forInsert();
      await _db
          .into(_db.relations)
          .insert(RelationMapper.toInsert(input, stamp));
      return _load(stamp.id);
    }),
  );

  @override
  FutureResult<Relation> update(String id, RelationInput input) => guard(
    'save the relation',
    () => _db.transaction(() async {
      await _db.requireActive(_db.relations, id, 'relation');
      await _validate(input, editing: id);
      final stamp = _stamper.forChange();
      await (_db.update(_db.relations)..where((r) => r.id.equals(id))).write(
        RelationMapper.toUpdate(input, stamp),
      );
      return _load(id);
    }),
  );

  @override
  FutureResult<Unit> delete(String id) => guard(
    'delete the relation',
    () => _db.transaction(() async {
      await _db.requireActive(_db.relations, id, 'relation');
      final stamp = _stamper.forChange();
      await (_db.update(_db.relations)..where((r) => r.id.equals(id))).write(
        RelationsCompanion(
          deletedAt: Value(stamp.updatedAt),
          updatedAt: Value(stamp.updatedAt),
          hlc: Value(stamp.hlc),
          deviceId: Value(stamp.deviceId),
        ),
      );
      return unit;
    }),
  );

  /// [editing]: the relation being changed, which mustn't count as its own
  /// double.
  Future<void> _validate(RelationInput input, {String? editing}) async {
    if (input.fromPersonId == input.toPersonId) {
      invalid('A relation needs two different people');
    }
    final found = await _db.activeIds(_db.people, [
      input.fromPersonId,
      input.toPersonId,
    ]);
    if (found.length != 2) invalid('Unknown person');
    await _db.requireTags({input.labelTagId}, const {TagKind.relation});
    await _refuseDouble(input, editing);
  }

  /// The same sentence twice says nothing new and draws a second line. For
  /// a label that goes both ways, the reverse is the same sentence too
  /// (vault: D050).
  Future<void> _refuseDouble(RelationInput input, String? editing) async {
    final label = await (_db.select(
      _db.tags,
    )..where((t) => t.id.equals(input.labelTagId))).getSingle();
    final both = label.mutual ?? false;
    final same =
        await (_db.select(_db.relations)..where(
              (r) =>
                  r.deletedAt.isNull() &
                  r.labelTagId.equals(input.labelTagId) &
                  ((r.fromPersonId.equals(input.fromPersonId) &
                          r.toPersonId.equals(input.toPersonId)) |
                      (Constant(both) &
                          r.fromPersonId.equals(input.toPersonId) &
                          r.toPersonId.equals(input.fromPersonId))),
            ))
            .get();
    if (same.any((r) => r.id != editing)) {
      throw const FailureException(DuplicateRelationFailure());
    }
  }

  Future<Relation> _load(String id) async {
    final row = await (_db.select(
      _db.relations,
    )..where((r) => r.id.equals(id) & r.deletedAt.isNull())).getSingleOrNull();
    if (row == null) notFound('No relation $id');
    return (await _withLabels([row])).single;
  }

  Future<List<Relation>> _withLabels(List<RelationRow> rows) async {
    final labelIds = rows.map((r) => r.labelTagId).toSet();
    final labels = {
      for (final tag in await (_db.select(
        _db.tags,
      )..where((t) => t.id.isIn(labelIds))).get())
        tag.id: TagMapper.toDomain(tag),
    };
    return [
      for (final row in rows)
        RelationMapper.toDomain(row, label: labels[row.labelTagId]!),
    ];
  }
}
