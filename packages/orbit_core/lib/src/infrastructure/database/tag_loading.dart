import 'package:drift/drift.dart';
import 'package:orbit_core/src/domain/tags/tag.dart';
import 'package:orbit_core/src/domain/tags/tag_kind.dart';
import 'package:orbit_core/src/infrastructure/core/guard.dart';
import 'package:orbit_core/src/infrastructure/database/link_writer.dart';
import 'package:orbit_core/src/infrastructure/database/orbit_database.dart';

extension TagLoading on OrbitDatabase {
  /// Your order first (vault: D049); tags you haven't placed come after.
  /// `IS NULL` sorts false (0) first, so placed tags lead.
  static const orderSql = 't.position IS NULL, t.position';

  /// Active tags linked to each of [ownerIds] through [link], by label.
  Future<Map<String, List<Tag>>> linkedTags(
    LinkTable link,
    Iterable<String> ownerIds,
  ) async {
    final ids = ownerIds.toSet();
    if (ids.isEmpty) return const {};
    final rows = await customSelect(
      'SELECT l.${link.ownerColumn} AS owner, t.id AS id, t.kind AS kind, '
      't.label AS label, t.mutual AS mutual FROM "${link.name}" l JOIN tags t ON t.id = l.tag_id '
      'WHERE l.deleted_at IS NULL AND t.deleted_at IS NULL '
      'AND l.${link.ownerColumn} IN (${List.filled(ids.length, '?').join(', ')}) '
      'ORDER BY ${TagLoading.orderSql}, t.label COLLATE NOCASE',
      variables: [for (final id in ids) Variable.withString(id)],
    ).get();
    final result = <String, List<Tag>>{};
    for (final row in rows) {
      result
          .putIfAbsent(row.read<String>('owner'), () => [])
          .add(
            Tag(
              id: row.read<String>('id'),
              kind: TagKind.values.byName(row.read<String>('kind')),
              label: row.read<String>('label'),
              mutual: row.readNullable<bool>('mutual') ?? false,
            ),
          );
    }
    return result;
  }

  /// Throws a validation failure unless every ID in [tagIds] is an active
  /// tag of one of the [allowed] kinds.
  Future<void> requireTags(Set<String> tagIds, Set<TagKind> allowed) async {
    if (tagIds.isEmpty) return;
    final found = await (select(
      tags,
    )..where((t) => t.id.isIn(tagIds) & t.deletedAt.isNull())).get();
    if (found.length != tagIds.length) invalid('Unknown tag');
    for (final tag in found) {
      if (!allowed.contains(tag.kind)) {
        invalid('A ${tag.kind.name} tag cannot be used here');
      }
    }
  }
}
