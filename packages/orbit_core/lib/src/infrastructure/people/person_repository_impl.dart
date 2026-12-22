import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:orbit_core/src/domain/core/clock.dart';
import 'package:orbit_core/src/domain/core/result.dart';
import 'package:orbit_core/src/domain/people/i_person_repository.dart';
import 'package:orbit_core/src/domain/people/person.dart';
import 'package:orbit_core/src/domain/people/person_input.dart';
import 'package:orbit_core/src/domain/people/person_photo.dart';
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
      await _savePhoto(stamp.id, input.photo, stamp.change);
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
      await _savePhoto(id, input.photo, stamp);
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

  @override
  Stream<Result<Map<String, String>>> watchPhotoVersions() =>
      _db.watchLoad({_db.personPhotos}, 'load photos', () async {
        // Without the photo column: it alone is nearly all of the data.
        final id = _db.personPhotos.personId;
        final version = _db.personPhotos.hlc;
        final rows =
            await (_db.selectOnly(_db.personPhotos)
                  ..addColumns([id, version])
                  ..where(_db.personPhotos.deletedAt.isNull()))
                .get();
        return {for (final row in rows) row.read(id)!: row.read(version)!};
      });

  @override
  FutureResult<Uint8List> loadPhoto(String personId) =>
      guard('load the photo', () async {
        final row = await (_db.select(
          _db.personPhotos,
        )..where((p) => p.personId.equals(personId))).getSingleOrNull();
        final photo = row?.photo;
        if (photo == null) notFound('No photo of $personId');
        return base64Decode(photo);
      });

  Future<void> _savePhoto(
    String personId,
    PhotoEdit edit,
    ChangeStamp stamp,
  ) async {
    switch (edit) {
      case PhotoUnchanged():
        return;
      case PhotoSet(:final jpeg):
        if (jpeg.isEmpty || jpeg.length > PersonPhoto.maxBytes) {
          invalid('A photo of ${jpeg.length} bytes can’t be saved');
        }
        final photo = Value(base64Encode(jpeg));
        await _db
            .into(_db.personPhotos)
            .insert(
              PersonPhotosCompanion.insert(
                personId: personId,
                photo: photo,
                createdAt: stamp.updatedAt,
                updatedAt: stamp.updatedAt,
                hlc: stamp.hlc,
                deviceId: stamp.deviceId,
              ),
              onConflict: DoUpdate(
                (_) => PersonPhotosCompanion(
                  photo: photo,
                  updatedAt: Value(stamp.updatedAt),
                  hlc: Value(stamp.hlc),
                  deviceId: Value(stamp.deviceId),
                  deletedAt: const Value(null),
                ),
              ),
            );
      case PhotoRemoved():
        await (_db.update(
              _db.personPhotos,
            )..where((p) => p.personId.equals(personId) & p.deletedAt.isNull()))
            .write(
              PersonPhotosCompanion(
                photo: const Value(null),
                updatedAt: Value(stamp.updatedAt),
                hlc: Value(stamp.hlc),
                deviceId: Value(stamp.deviceId),
                deletedAt: Value(stamp.updatedAt),
              ),
            );
    }
  }

  /// Checks what value objects can't, and returns the cleaned name.
  Future<String> _validate(PersonInput input) async {
    final name = cleanText(input.name);
    if (name == null) invalid('A person needs a name');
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
