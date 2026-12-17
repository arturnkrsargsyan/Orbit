import 'package:drift/drift.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:orbit_core/src/domain/core/result.dart';
import 'package:orbit_core/src/domain/core/value_objects/local_date.dart';
import 'package:orbit_core/src/domain/moods/i_mood_repository.dart';
import 'package:orbit_core/src/domain/moods/mood_entry.dart';
import 'package:orbit_core/src/domain/moods/mood_input.dart';
import 'package:orbit_core/src/domain/tags/tag_kind.dart';
import 'package:orbit_core/src/infrastructure/core/guard.dart';
import 'package:orbit_core/src/infrastructure/database/database_watch.dart';
import 'package:orbit_core/src/infrastructure/database/link_writer.dart';
import 'package:orbit_core/src/infrastructure/database/local_day_filter.dart';
import 'package:orbit_core/src/infrastructure/database/orbit_database.dart';
import 'package:orbit_core/src/infrastructure/database/record_stamper.dart';
import 'package:orbit_core/src/infrastructure/database/tag_loading.dart';
import 'package:orbit_core/src/infrastructure/moods/mood_loading.dart';
import 'package:orbit_core/src/infrastructure/moods/mood_mapper.dart';

@LazySingleton(as: IMoodRepository)
class MoodRepositoryImpl implements IMoodRepository {
  MoodRepositoryImpl(this._db, this._stamper) : _links = LinkWriter(_db);

  final OrbitDatabase _db;
  final RecordStamper _stamper;
  final LinkWriter _links;

  Set<TableInfo<Table, Object?>> get _tables => {
    _db.moodEntries,
    _db.moodTags,
    _db.tags,
  };

  @override
  Stream<Result<List<MoodEntry>>> watchDays(LocalDate from, LocalDate to) =>
      _db.watchLoad(_tables, 'load moods', () async {
        final m = _db.moodEntries;
        final rows =
            await (_db.select(m)
                  ..where(
                    (e) =>
                        e.deletedAt.isNull() &
                        localDayFilter(
                          e.occurredAt,
                          e.utcOffsetMinutes,
                          from,
                          to,
                        ),
                  )
                  ..orderBy([(e) => OrderingTerm.asc(e.occurredAt)]))
                .get();
        return _db.moodEntriesFrom(rows);
      });

  @override
  Stream<Result<List<MoodEntry>>> watchAll() =>
      _db.watchLoad(_tables, 'load moods', () async {
        final m = _db.moodEntries;
        final rows =
            await (_db.select(m)
                  ..where((e) => e.deletedAt.isNull())
                  ..orderBy([(e) => OrderingTerm.asc(e.occurredAt)]))
                .get();
        return _db.moodEntriesFrom(rows);
      });

  @override
  Stream<Result<MoodEntry>> watch(String id) =>
      _db.watchLoad(_tables, 'load the mood', () => _load(id));

  @override
  Stream<Result<bool>> watchHasAny() =>
      _db.watchLoad({_db.moodEntries}, 'check for moods', () async {
        final any =
            await (_db.select(_db.moodEntries)
                  ..where((e) => e.deletedAt.isNull())
                  ..limit(1))
                .getSingleOrNull();
        return any != null;
      });

  @override
  Stream<Result<MoodEntry?>> watchLatest() =>
      _db.watchLoad(_tables, 'load the latest mood', () async {
        final row =
            await (_db.select(_db.moodEntries)
                  ..where((e) => e.deletedAt.isNull())
                  ..orderBy([(e) => OrderingTerm.desc(e.occurredAt)])
                  ..limit(1))
                .getSingleOrNull();
        return row == null ? null : (await _db.moodEntriesFrom([row])).single;
      });

  @override
  FutureResult<MoodEntry> create(MoodInput input) => guard(
    'save the mood',
    () => _db.transaction(() async {
      await _db.requireTags(input.tagIds, const {TagKind.mood});
      final stamp = _stamper.forInsert();
      await _db.into(_db.moodEntries).insert(MoodMapper.toInsert(input, stamp));
      await _links.setLinks(
        _db.moodTagLinks,
        stamp.id,
        input.tagIds,
        stamp.change,
      );
      return _load(stamp.id);
    }),
  );

  @override
  FutureResult<MoodEntry> update(String id, MoodInput input) => guard(
    'save the mood',
    () => _db.transaction(() async {
      await _db.requireActive(_db.moodEntries, id, 'mood');
      await _db.requireTags(input.tagIds, const {TagKind.mood});
      final stamp = _stamper.forChange();
      await (_db.update(_db.moodEntries)..where((e) => e.id.equals(id))).write(
        MoodMapper.toUpdate(input, stamp),
      );
      await _links.setLinks(_db.moodTagLinks, id, input.tagIds, stamp);
      return _load(id);
    }),
  );

  @override
  FutureResult<Unit> delete(String id) => guard(
    'delete the mood',
    () => _db.transaction(() async {
      await _db.requireActive(_db.moodEntries, id, 'mood');
      final stamp = _stamper.forChange();
      await (_db.update(_db.moodEntries)..where((e) => e.id.equals(id))).write(
        MoodEntriesCompanion(
          deletedAt: Value(stamp.updatedAt),
          updatedAt: Value(stamp.updatedAt),
          hlc: Value(stamp.hlc),
          deviceId: Value(stamp.deviceId),
        ),
      );
      await _links.deleteAllWhere(_db.moodTagLinks, 'mood_entry_id', id, stamp);
      return unit;
    }),
  );

  Future<MoodEntry> _load(String id) async {
    final row = await (_db.select(
      _db.moodEntries,
    )..where((e) => e.id.equals(id) & e.deletedAt.isNull())).getSingleOrNull();
    if (row == null) notFound('No mood $id');
    return (await _db.moodEntriesFrom([row])).single;
  }
}
