import 'package:orbit_core/orbit_core.dart';

/// Words the map shows.
abstract final class MapLabels {
  /// "Colleagues · 9" from the group's most common relation label; "9
  /// people" when it has none.
  static String group(MapGroup group) {
    final count = group.personIds.length;
    final name = group.name;
    if (name == null || name.trim().isEmpty) return '$count people';
    final plural = _plural(name.trim());
    return '${plural[0].toUpperCase()}${plural.substring(1)} · $count';
  }

  /// English plural for a relation label's last word: boss → bosses,
  /// family → families, friend → friends.
  static String _plural(String label) {
    final lower = label.toLowerCase();
    if (RegExp(r'(s|sh|ch|x|z)$').hasMatch(lower)) return '${label}es';
    if (RegExp(r'[^aeiou]y$').hasMatch(lower)) {
      return '${label.substring(0, label.length - 1)}ies';
    }
    return '${label}s';
  }
}
