import 'package:drift/drift.dart';
import 'package:orbit_core/src/infrastructure/database/tables/people.dart';
import 'package:orbit_core/src/infrastructure/database/tables/sync_metadata.dart';
import 'package:orbit_core/src/infrastructure/database/tables/tags.dart';

/// "[from] is [to]'s [label]", e.g. "Anna is Ben's teacher" (vault: D005).
@DataClassName('RelationRow')
@TableIndex(name: 'relations_from', columns: {#fromPersonId})
@TableIndex(name: 'relations_to', columns: {#toPersonId})
class Relations extends Table with SyncMetadata {
  TextColumn get id => text()();

  @ReferenceName('relationsFrom')
  TextColumn get fromPersonId =>
      text().references(People, #id, initiallyDeferred: true)();

  @ReferenceName('relationsTo')
  TextColumn get toPersonId =>
      text().references(People, #id, initiallyDeferred: true)();

  /// A tag of kind `relation`.
  TextColumn get labelTagId =>
      text().references(Tags, #id, initiallyDeferred: true)();

  TextColumn get note => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<String> get customConstraints => const [
    'CHECK (from_person_id <> to_person_id)',
  ];
}
