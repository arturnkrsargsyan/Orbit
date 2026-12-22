import 'package:orbit/presentation/core/utils/date_labels.dart';
import 'package:orbit_core/orbit_core.dart';

/// Words the map shows.
abstract final class MapLabels {
  /// "LLL · 10" for a group tag, as you wrote it; "Colleagues · 9" from
  /// an island's most common relation label; "9 people" when it has none.
  static String group(MapGroup group) {
    final count = group.personIds.length;
    final name = group.name?.trim();
    if (name == null || name.isEmpty) return '$count people';
    if (group.tag != null) return '$name · $count';
    final plural = _plural(name);
    return '${plural[0].toUpperCase()}${plural.substring(1)} · $count';
  }

  /// "Also in Work, Gym": [person]'s groups other than [island]'s; null
  /// when there are none.
  static String? alsoIn(Person person, MapGroup? island) {
    final others = [
      for (final tag in person.tagsOf(TagKind.group))
        if (tag.id != island?.tag?.id) tag.label,
    ];
    return others.isEmpty ? null : 'Also in ${others.join(', ')}';
  }

  static String closeness(MapPerson person) => 'Closeness ${person.closeness}';

  /// "Seen today", "Seen 3 days ago", "Not met yet".
  static String lastSeen(MapPerson person, LocalDate today) {
    final seen = person.lastSeen;
    if (seen == null) return 'Not met yet';
    return 'Seen ${DateLabels.lastDay(seen, today).toLowerCase()}';
  }

  /// What the dot's colour means, in words (the Insights rule; never
  /// "causes", vault: D014).
  static String lift(Lift? lift) => switch (lift) {
    Lift.lifts => 'Usually lifts you',
    Lift.drains => 'Usually drains you',
    Lift.steady => 'Neither lifts nor drains you',
    null => 'Not enough data yet',
  };

  /// "1 connection", "4 connections", "No connections".
  static String connections(int count) => switch (count) {
    0 => 'No connections',
    1 => '1 connection',
    _ => '$count connections',
  };

  /// "Recently seen" filter choices, in the dots' fading steps.
  static const seenFilters = {
    MapSeenFilter.lastMonth: 'In the last month',
    MapSeenFilter.notInAMonth: 'Not in a month',
    MapSeenFilter.notInThreeMonths: 'Not in 3 months',
  };

  /// The filter sheet's button: "Show everyone", "Show 12 of 200".
  static String filterButton(int? matching, int total) =>
      matching == null ? 'Show everyone' : 'Show $matching of $total';

  /// The note on the map while a filter is on: "12 of 200 stand out".
  static String filtered(int matching, int total) =>
      '$matching of $total stand out';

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
