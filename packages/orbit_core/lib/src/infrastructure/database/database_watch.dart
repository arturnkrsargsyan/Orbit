import 'dart:async';

import 'package:drift/drift.dart';
import 'package:orbit_core/src/domain/core/result.dart';
import 'package:orbit_core/src/infrastructure/core/guard.dart';
import 'package:orbit_core/src/infrastructure/database/orbit_database.dart';

extension DatabaseWatch on OrbitDatabase {
  /// Runs [load] now and again after every committed change to [tables].
  ///
  /// Repositories build entities from several tables (a person and their
  /// tags), so they watch all of them and reload the whole result.
  Stream<Result<T>> watchLoad<T>(
    Set<ResultSetImplementation<dynamic, dynamic>> tables,
    String what,
    Future<T> Function() load,
  ) async* {
    // Listen before the first load, so a change during it is not missed.
    final changes = StreamController<void>();
    final subscription = tableUpdates(TableUpdateQuery.onAllTables(tables))
        .listen(changes.add);
    try {
      yield await guard(what, load);
      await for (final _ in changes.stream) {
        yield await guard(what, load);
      }
    } finally {
      await subscription.cancel();
      // Not awaited: if the stream was cancelled before [changes] got a
      // listener, its close future never completes.
      unawaited(changes.close());
    }
  }

  /// Which of [ids] exist in [table] and are not deleted.
  Future<Set<String>> activeIds(
    TableInfo<Table, Object?> table,
    Iterable<String> ids,
  ) async {
    final unique = ids.toSet();
    if (unique.isEmpty) return const {};
    final rows = await customSelect(
      'SELECT id FROM "${table.actualTableName}" '
      'WHERE deleted_at IS NULL AND id IN (${_placeholders(unique.length)})',
      variables: [for (final id in unique) Variable.withString(id)],
    ).get();
    return {for (final row in rows) row.read<String>('id')};
  }

  /// Throws a not-found failure unless [id] exists in [table] and is not
  /// deleted.
  Future<void> requireActive(
    TableInfo<Table, Object?> table,
    String id,
    String what,
  ) async {
    if ((await activeIds(table, [id])).isEmpty) notFound('No $what $id');
  }
}

String _placeholders(int count) => List.filled(count, '?').join(', ');
