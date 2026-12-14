import 'package:orbit_core/src/domain/core/value_objects/local_date.dart';
import 'package:orbit_core/src/domain/insights/person_effect.dart';
import 'package:orbit_core/src/domain/people/person.dart';

/// How long ago you last met someone, which the map shows as fading
/// (vault: D037, on trial).
enum MapRecency {
  /// Met within [MapPerson.recentDays].
  recent,

  /// Met within [MapPerson.fadingDays], not lately.
  fading,

  /// Not met for longer, or never.
  faded,
}

/// One dot on the map: a person and what the dot shows about them.
final class MapPerson {
  const MapPerson({
    required this.person,
    required this.recentCount,
    required this.size,
    required this.lift,
    required this.lastSeen,
    required this.recency,
  });

  /// Dot size counts interactions in this many days: about a season, so a
  /// busy month doesn't swell a dot and a quiet one doesn't shrink it.
  static const int sizeDays = 90;

  /// Met this recently, the dot is at full strength: about a month.
  static const int recentDays = 30;

  /// Met longer ago than this, the dot is faint; matches [sizeDays], so a
  /// faint dot is also always the smallest.
  static const int fadingDays = sizeDays;

  final Person person;

  /// Interactions in the last [sizeDays] days, today included.
  final int recentCount;

  /// [recentCount] against the busiest person's, 0–1.
  final double size;

  /// Whether time together usually lifts you; null while there isn't
  /// enough data (the Insights rule).
  final Lift? lift;

  /// The day of the last interaction; null if never.
  final LocalDate? lastSeen;

  final MapRecency recency;

  String get id => person.id;

  int get closeness => person.closeness.value;

  String get initials => initialsOf(person.name);

  /// "Anna Hart" → "AH", "Anna" → "A", "anna de la Cruz" → "AC".
  static String initialsOf(String name) {
    final words = name.trim().split(RegExp(r'\s+'))
      ..removeWhere((w) => w.isEmpty);
    if (words.isEmpty) return '?';
    String first(String word) => String.fromCharCode(word.runes.first);
    final letters = words.length == 1
        ? first(words.first)
        : first(words.first) + first(words.last);
    return letters.toUpperCase();
  }

  static MapRecency recencyOf(LocalDate? lastSeen, LocalDate today) {
    if (lastSeen == null) return MapRecency.faded;
    final days = lastSeen.daysUntil(today);
    if (days <= recentDays) return MapRecency.recent;
    if (days <= fadingDays) return MapRecency.fading;
    return MapRecency.faded;
  }
}
