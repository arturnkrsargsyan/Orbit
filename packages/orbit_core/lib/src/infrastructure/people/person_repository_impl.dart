import 'package:drift/drift.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:orbit_core/src/domain/core/clock.dart';
import 'package:orbit_core/src/domain/core/result.dart';
import 'package:orbit_core/src/domain/people/i_person_repository.dart';
import 'package:orbit_core/src/domain/people/person.dart';
import 'package:orbit_core/src/domain/people/person_input.dart';
import 'package:orbit_core/src/infrastructure/core/guard.dart';
import 'package:orbit_core/src/infrastructure/core/text_cleaning.dart';
import 'package:orbit_core/src/infrastructure/database/database_watch.dart';
import 'package:orbit_core/src/infrastructure/database/link_writer.dart';
import 'package:orbit_core/src/infrastructure/database/orbit_database.dart';
import 'package:orbit_core/src/infrastructure/database/record_stamper.dart';
import 'package:orbit_core/src/infrastructure/database/tag_loading.dart';
import 'package:orbit_core/src/infrastructure/people/person_mapper.dart';

@LazySingleton(as: IPersonRepository)
class PersonRepositoryImpl implements IPersonRepository {
  PersonRepositoryImpl(this._db, this._stamper, this._clock)
    : _links = LinkWriter(_db);

  final OrbitDatabase _db;
  final RecordStamper _stamper;
  final Clock _clock;
  final LinkWriter _links;

  Set<TableInfo<Table, Object?>> get _tables => {
    _db.people,
    _db.personTags,
    _db.tags,
  };

  @override
  Stream<Result<List<Person>>> watchAll({bool includeArchived = false}) =>
      _db.watchLoad(_tables, 'load people', () async {
        final query = _db.select(_db.people)
          ..where(
            (p) => includeArchived
                ? p.deletedAt.isNull()
                : p.deletedAt.isNull() & p.archivedAt.isNull(),
          )
          ..orderBy([(p) => OrderingTerm.asc(p.name.collate(Collate.noCase))]);
        return _withTags(await query.get());
      });

  @override
  Stream<Result<Person>> watch(String id) =>
      _db.watchLoad(_tables, 'load the person', () => _load(id));

  @override
  FutureResult<Person> create(PersonInput input) => guard(
    'save the person',
    () => _db.transaction(() async {
      final name = await _validate(input);
      final stamp = _stamper.forInsert();
      await _db
          .into(_db.people)
          .insert(PersonMapper.toInsert(input, name: name, stamp: stamp));
      await _links.setLinks(
        _db.personTagLinks,
        stamp.id,
        input.tagIds,
        stamp.change,
      );
      return _load(stamp.id);
    }),
  );

  @override
  FutureResult<Person> update(String id, PersonInput input) => guard(
    'save the person',
    () => _db.transaction(() async {
      await _db.requireActive(_db.people, id, 'person');
      final name = await _validate(input);
      final stamp = _stamper.forChange();
      await (_db.update(_db.people)..where((p) => p.id.equals(id))).write(
        PersonMapper.toUpdate(input, name: name, stamp: stamp),
      );
      await _links.setLinks(_db.personTagLinks, id, input.tagIds, stamp);
      return _load(id);
    }),
  );

  @override
  FutureResult<Unit> archive(String id) => guard(
    'archive the person',
    () => _setArchivedAt(id, _clock.nowUtc().millisecondsSinceEpoch),
  );

  @override
  FutureResult<Unit> restore(String id) =>
      guard('restore the person', () => _setArchivedAt(id, null));

  Future<Unit> _setArchivedAt(String id, int? archivedAt) =>
      _db.transaction(() async {
        await _db.requireActive(_db.people, id, 'person');
        final stamp = _stamper.forChange();
        await (_db.update(_db.people)..where((p) => p.id.equals(id))).write(
          PeopleCompanion(
            archivedAt: Value(archivedAt),
            updatedAt: Value(stamp.updatedAt),
            hlc: Value(stamp.hlc),
            deviceId: Value(stamp.deviceId),
          ),
        );
        return unit;
      });

  /// Checks what value objects can't, and returns the cleaned name.
  Future<String> _validate(PersonInput input) async {
    final name = cleanText(input.name);
    if (name == null) invalid('A person needs a name');
    final goal = input.contactGoalDays;
    if (goal != null && goal < 1) {
      invalid('Contact goal must be at least 1 day');
    }
    final birthday = input.birthday;
    if (!birthday.isEmpty && !birthday.hasDayAndMonth) {
      invalid('A birthday needs a day and a month');
    }
    await _db.requireTags(input.tagIds, PersonInput.allowedTagKinds);
    return name;
  }

  Future<Person> _load(String id) async {
    final row = await (_db.select(
      _db.people,
    )..where((p) => p.id.equals(id) & p.deletedAt.isNull())).getSingleOrNull();
    if (row == null) notFound('No person $id');
    return (await _withTags([row])).single;
  }

  Future<List<Person>> _withTags(List<PersonRow> rows) async {
    final tags = await _db.linkedTags(
      _db.personTagLinks,
      rows.map((r) => r.id),
    );
    return [
      for (final row in rows)
        PersonMapper.toDomain(row, tags: tags[row.id] ?? const []),
    ];
  }
}
