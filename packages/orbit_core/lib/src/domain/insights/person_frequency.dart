import 'package:orbit_core/src/domain/core/value_objects/local_date.dart';
import 'package:orbit_core/src/domain/insights/insight_thresholds.dart';
import 'package:orbit_core/src/domain/interactions/interaction.dart';

/// How often you've seen someone lately against your usual.
final class PersonFrequency {
  PersonFrequency._({
    required this.personId,
    required this.period,
    required this.recent,
    required this.usualPerPeriod,
  });

  /// [interactions] are this person's, in any order.
  factory PersonFrequency.of(
    String personId,
    List<Interaction> interactions, {
    required LocalDate today,
    int period = InsightThresholds.frequencyRecentDays,
  }) {
    // The recent window is the last [period] days, today included.
    final recentStart = today.addDays(1 - period);
    var recent = 0;
    LocalDate? first;
    for (final interaction in interactions) {
      final date = interaction.moment.date;
      if (!date.isBefore(recentStart)) recent++;
      if (first == null || date.isBefore(first)) first = date;
    }

    double? usual;
    if (first != null) {
      final history = first
          .daysUntil(recentStart)
          .clamp(0, InsightThresholds.frequencyHistoryDays);
      if (history >= InsightThresholds.frequencyMinHistoryDays) {
        final historyStart = recentStart.addDays(-history);
        final before = interactions.where((i) {
          final date = i.moment.date;
          return !date.isBefore(historyStart) && date.isBefore(recentStart);
        }).length;
        usual = before / (history / period);
      }
    }
    return PersonFrequency._(
      personId: personId,
      period: period,
      recent: recent,
      usualPerPeriod: usual,
    );
  }

  final String personId;

  /// Interactions in the last [period] days.
  final int recent;

  /// Interactions per [period] days before that; null without enough
  /// history.
  final double? usualPerPeriod;

  /// Days per period: 30 by default.
  final int period;

  /// Seen less than usual lately; null without enough history. Against the
  /// usual as a whole number: 20 times isn't less than a usual 20.3.
  bool? get isLessThanUsual {
    final usual = usualPerPeriod;
    return usual == null ? null : recent < usual.round();
  }

  @override
  String toString() =>
      '$recent in $period days'
      '${usualPerPeriod == null ? '' : ', usually ${usualPerPeriod!.toStringAsFixed(1)}'}';
}
