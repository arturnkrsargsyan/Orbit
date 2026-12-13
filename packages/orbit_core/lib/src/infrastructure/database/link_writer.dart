import 'package:drift/drift.dart';
import 'package:orbit_core/src/infrastructure/database/orbit_database.dart';
import 'package:orbit_core/src/infrastructure/database/record_stamper.dart';

/// One link table: its owner column (e.g. `person_id`) and the column of
/// what is linked (e.g. `tag_id`).
final class LinkTable {
  const LinkTable(this.table, this.ownerColumn, this.otherColumn);

  final TableInfo<Table, Object?> table;
  final String ownerColumn;
  final String otherColumn;

  String get name => table.actualTableName;
}

/// Writes link tables the sync-friendly way (vault: D032): rows are never
/// removed; a removed link gets `deleted_at`, a re-added one is revived.
class LinkWriter {
  LinkWriter(this._db);

  final OrbitDatabase _db;

  /// Makes the active links of [ownerId] exactly [otherIds].
  Future<void> setLinks(
    LinkTable link,
    String ownerId,
    Set<String> otherIds,
    ChangeStamp stamp,
  ) async {
    final current = await activeLinks(link, ownerId);
    for (final removed in current.difference(otherIds)) {
      await _db.customUpdate(
        'UPDATE "${link.name}" SET deleted_at = ?, updated_at = ?, hlc = ?, '
        'device_id = ? WHERE ${link.ownerColumn} = ? '
        'AND ${link.otherColumn} = ? AND deleted_at IS NULL',
        variables: [
          ..._stampVariables(stamp, deleted: true),
          Variable.withString(ownerId),
          Variable.withString(removed),
        ],
        updates: {link.table},
        updateKind: UpdateKind.update,
      );
    }
    for (final added in otherIds.difference(current)) {
      await _db.customInsert(
        'INSERT INTO "${link.name}" (${link.ownerColumn}, ${link.otherColumn}, '
        'created_at, updated_at, hlc, device_id) VALUES (?, ?, ?, ?, ?, ?) '
        'ON CONFLICT (${link.ownerColumn}, ${link.otherColumn}) DO UPDATE SET '
        'deleted_at = NULL, updated_at = excluded.updated_at, '
        'hlc = excluded.hlc, device_id = excluded.device_id',
        variables: [
          Variable.withString(ownerId),
          Variable.withString(added),
          Variable.withInt(stamp.updatedAt),
          ..._stampVariables(stamp, deleted: false),
        ],
        updates: {link.table},
      );
    }
  }

  /// Marks every active link where [column] equals [id] as deleted.
  Future<void> deleteAllWhere(
    LinkTable link,
    String column,
    String id,
    ChangeStamp stamp,
  ) => _db.customUpdate(
    'UPDATE "${link.name}" SET deleted_at = ?, updated_at = ?, hlc = ?, '
    'device_id = ? WHERE $column = ? AND deleted_at IS NULL',
    variables: [
      ..._stampVariables(stamp, deleted: true),
      Variable.withString(id),
    ],
    updates: {link.table},
    updateKind: UpdateKind.update,
  );

  Future<Set<String>> activeLinks(LinkTable link, String ownerId) async {
    final rows = await _db
        .customSelect(
          'SELECT ${link.otherColumn} AS other FROM "${link.name}" '
          'WHERE ${link.ownerColumn} = ? AND deleted_at IS NULL',
          variables: [Variable.withString(ownerId)],
        )
        .get();
    return {for (final row in rows) row.read<String>('other')};
  }

  /// `deleted_at` (when [deleted]), `updated_at`, `hlc`, `device_id`.
  static List<Variable<Object>> _stampVariables(
    ChangeStamp stamp, {
    required bool deleted,
  }) => [
    if (deleted) Variable.withInt(stamp.updatedAt),
    Variable.withInt(stamp.updatedAt),
    Variable.withString(stamp.hlc),
    Variable.withString(stamp.deviceId),
  ];
}

/// The link tables, described once.
extension LinkTables on OrbitDatabase {
  LinkTable get personTagLinks => LinkTable(personTags, 'person_id', 'tag_id');

  LinkTable get participantLinks =>
      LinkTable(interactionParticipants, 'interaction_id', 'person_id');

  LinkTable get interactionTagLinks =>
      LinkTable(interactionTags, 'interaction_id', 'tag_id');

  LinkTable get moodTagLinks => LinkTable(moodTags, 'mood_entry_id', 'tag_id');

  LinkTable get planPeopleLinks =>
      LinkTable(planPeople, 'plan_id', 'person_id');
}
