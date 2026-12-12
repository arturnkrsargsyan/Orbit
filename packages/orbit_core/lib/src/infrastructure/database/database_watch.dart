import 'dart:async';

import 'package:drift/drift.dart';
import 'package:orbit_core/src/domain/core/result.dart';
import 'package:orbit_core/src/infrastructure/core/guard.dart';
import 'package:orbit_core/src/infrastructure/database/orbit_database.dart';

extension DatabaseWatch on OrbitDatabase {
  /// Runs [load] now and again after every committed change to [tables].
  ///
  /// Repositories build entities from several tables (a person and their
  /// tags), so they watch all of them and reload the whole result. Changes
  /// that arrive during a load cause one more load, not one per change.
  ///
  /// Built on a [StreamController] rather than `async*`: cancelling an
  /// `async*` stream parked in `await for` never completes, which leaked the
  /// table listener every time a screen stopped watching.
  Stream<Result<T>> watchLoad<T>(
    Set<ResultSetImplementation<dynamic, dynamic>> tables,
    String what,
    Future<T> Function() load,
  ) {
    late final StreamController<Result<T>> controller;
    StreamSubscription<Set<TableUpdate>>? updates;
    var loading = false;
    var dirty = false;

    Future<void> reload() async {
      if (loading) {
        dirty = true;
        return;
      }
      loading = true;
      do {
        dirty = false;
        final result = await guard(what, load);
        if (controller.isClosed) return;
        controller.add(result);
      } while (dirty);
      loading = false;
    }

    controller = StreamController<Result<T>>(
      onListen: () {
        // Listen before the first load, so a change during it is not missed.
        updates = tableUpdates(TableUpdateQuery.onAllTables(tables))
            .listen((_) => unawaited(reload()));
        unawaited(reload());
      },
      onCancel: () async {
        await updates?.cancel();
        await controller.close();
      },
    );
    return controller.stream;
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
