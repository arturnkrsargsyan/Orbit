import 'package:drift/drift.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:orbit_core/src/domain/core/result.dart';
import 'package:orbit_core/src/domain/tags/i_tag_repository.dart';
import 'package:orbit_core/src/domain/tags/tag.dart';
import 'package:orbit_core/src/domain/tags/tag_kind.dart';
import 'package:orbit_core/src/infrastructure/core/guard.dart';
import 'package:orbit_core/src/infrastructure/database/database_watch.dart';
import 'package:orbit_core/src/infrastructure/database/link_writer.dart';
import 'package:orbit_core/src/infrastructure/database/orbit_database.dart';
import 'package:orbit_core/src/infrastructure/database/record_stamper.dart';
import 'package:orbit_core/src/infrastructure/database/tag_loading.dart';
import 'package:orbit_core/src/infrastructure/tags/tag_mapper.dart';

@LazySingleton(as: ITagRepository)
class TagRepositoryImpl implements ITagRepository {
  TagRepositoryImpl(this._db, this._stamper) : _links = LinkWriter(_db);

  final OrbitDatabase _db;
  final RecordStamper _stamper;
  final LinkWriter _links;

  /// How often a tag is used: active links plus relations using it as label.
  static const _usesSql = '''
    (SELECT COUNT(*) FROM person_tags l WHERE l.tag_id = t.id AND l.deleted_at IS NULL)
    + (SELECT COUNT(*) FROM interaction_tags l WHERE l.tag_id = t.id AND l.deleted_at IS NULL)
    + (SELECT COUNT(*) FROM mood_tags l WHERE l.tag_id = t.id AND l.deleted_at IS NULL)
    + (SELECT COUNT(*) FROM relations r WHERE r.label_tag_id = t.id AND r.deleted_at IS NULL)
  ''';

  @override
  Stream<Result<List<Tag>>> watchByKind(TagKind kind) => _db.watchLoad(
    {
      _db.tags,
      _db.personTags,
      _db.interactionTags,
      _db.moodTags,
      _db.relations,
    },
    'load tags',
    () async {
      final rows = await _db
          .customSelect(
            'SELECT t.id AS id, t.label AS label, t.mutual AS mutual, '
            '$_usesSql AS uses FROM tags t '
            'WHERE t.kind = ? AND t.deleted_at IS NULL '
            'ORDER BY ${TagLoading.orderSql}, uses DESC, '
            't.label COLLATE NOCASE',
            variables: [Variable.withString(kind.name)],
          )
          .get();
      return [
        for (final row in rows)
          Tag(
            id: row.read<String>('id'),
            kind: kind,
            label: row.read<String>('label'),
            mutual: row.readNullable<bool>('mutual') ?? false,
          ),
      ];
    },
  );

  @override
  FutureResult<Tag> findOrCreate(TagKind kind, String label) =>
      guard('save the tag', () {
        final normalised = _requireLabel(label);
        return _db.transaction(() async {
          final existing = await _findByLabel(kind, normalised);
          if (existing != null) return TagMapper.toDomain(existing);

          final stamp = _stamper.forInsert();
          await _db
              .into(_db.tags)
              .insert(TagMapper.toInsert(kind, normalised, stamp));
          return Tag(id: stamp.id, kind: kind, label: normalised);
        });
      });

  @override
  FutureResult<Tag> rename(String id, String label) =>
      guard('rename the tag', () {
        final normalised = _requireLabel(label);
        return _db.transaction(() async {
          final tag = await _activeTag(id);
          final clash = await _findByLabel(tag.kind, normalised);
          if (clash != null && clash.id != id) {
            invalid('A ${tag.kind.name} tag "${clash.label}" already exists');
          }
          final stamp = _stamper.forChange();
          await (_db.update(_db.tags)..where((t) => t.id.equals(id))).write(
            TagMapper.toRename(normalised, stamp),
          );
          return TagMapper.toDomain(tag).copyWith(label: normalised);
        });
      });

  @override
  FutureResult<Unit> delete(String id) => guard(
    'delete the tag',
    () => _db.transaction(() async {
      await _activeTag(id);
      final usedBy = await (_db.select(
        _db.relations,
      )..where((r) => r.labelTagId.equals(id) & r.deletedAt.isNull())).get();
      if (usedBy.isNotEmpty) {
        invalid('This label is used by ${usedBy.length} relation(s)');
      }

      final stamp = _stamper.forChange();
      await (_db.update(_db.tags)..where((t) => t.id.equals(id))).write(
        TagsCompanion(
          deletedAt: Value(stamp.updatedAt),
          updatedAt: Value(stamp.updatedAt),
          hlc: Value(stamp.hlc),
          deviceId: Value(stamp.deviceId),
        ),
      );
      for (final link in [
        _db.personTagLinks,
        _db.interactionTagLinks,
        _db.moodTagLinks,
      ]) {
        await _links.deleteAllWhere(link, 'tag_id', id, stamp);
      }
      return unit;
    }),
  );

  @override
  FutureResult<Tag> setMutual(String id, {required bool mutual}) =>
      guard('save the label', () {
        return _db.transaction(() async {
          final tag = await _activeTag(id);
          if (tag.kind != TagKind.relation) {
            invalid('Only connection labels go both ways');
          }
          final stamp = _stamper.forChange();
          await (_db.update(_db.tags)..where((t) => t.id.equals(id))).write(
            TagsCompanion(
              mutual: Value(mutual),
              updatedAt: Value(stamp.updatedAt),
              hlc: Value(stamp.hlc),
              deviceId: Value(stamp.deviceId),
            ),
          );
          return TagMapper.toDomain(tag).copyWith(mutual: mutual);
        });
      });

  @override
  FutureResult<Unit> reorder(TagKind kind, List<String> ids) => guard(
    'reorder the tags',
    () => _db.transaction(() async {
      final rows = await (_db.select(
        _db.tags,
      )..where((t) => t.kind.equalsValue(kind) & t.deletedAt.isNull())).get();
      final byId = {for (final row in rows) row.id: row};
      if (ids.length != byId.length ||
          ids.toSet().length != ids.length ||
          !ids.every(byId.containsKey)) {
        invalid('The order must list every ${kind.name} tag once');
      }
      final stamp = _stamper.forChange();
      for (final (position, id) in ids.indexed) {
        // Only moved tags get a new clock, so sync sends just those.
        if (byId[id]!.position == position) continue;
        await (_db.update(_db.tags)..where((t) => t.id.equals(id))).write(
          TagsCompanion(
            position: Value(position),
            updatedAt: Value(stamp.updatedAt),
            hlc: Value(stamp.hlc),
            deviceId: Value(stamp.deviceId),
          ),
        );
      }
      return unit;
    }),
  );

  static String _requireLabel(String label) {
    final normalised = TagLabel.normalise(label);
    if (normalised.isEmpty) invalid('A tag needs a label');
    return normalised;
  }

  Future<TagRow> _activeTag(String id) async {
    final tag = await (_db.select(
      _db.tags,
    )..where((t) => t.id.equals(id) & t.deletedAt.isNull())).getSingleOrNull();
    return tag ?? notFound('No tag $id');
  }

  /// SQLite's `lower()` only knows ASCII, so labels are compared in Dart.
  Future<TagRow?> _findByLabel(TagKind kind, String label) async {
    final key = TagLabel.matchKey(label);
    final sameKind =
        await (_db.select(_db.tags)
              ..where((t) => t.kind.equalsValue(kind) & t.deletedAt.isNull())
              ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]))
            .get();
    for (final row in sameKind) {
      if (TagLabel.matchKey(row.label) == key) return row;
    }
    return null;
  }
}
