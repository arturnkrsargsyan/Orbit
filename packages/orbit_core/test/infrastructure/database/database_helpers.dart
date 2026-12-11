import 'package:orbit_core/src/infrastructure/database/orbit_database.dart';

/// Sync columns with fixed values, for raw SQL inserts in tests.
const syncColumns = 'created_at, updated_at, hlc, device_id';
const syncValues = "1, 1, '000000000000001-00000-d', 'd'";

Future<void> insertPerson(
  OrbitDatabase db, {
  String id = 'p1',
  String name = 'Anna',
  String extraColumns = '',
  String extraValues = '',
  int closeness = 5,
}) => db.customStatement(
  'INSERT INTO people (id, name, closeness, $syncColumns$extraColumns) '
  "VALUES ('$id', '$name', $closeness, $syncValues$extraValues)",
);

Future<void> insertTag(
  OrbitDatabase db, {
  String id = 't1',
  String label = 'friend',
  String kind = 'role',
}) => db.customStatement(
  'INSERT INTO tags (id, label, kind, $syncColumns) '
  "VALUES ('$id', '$label', '$kind', $syncValues)",
);
