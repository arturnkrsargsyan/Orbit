import 'package:orbit_core/src/domain/core/value_objects/local_date.dart';
import 'package:orbit_core/src/domain/insights/insight.dart';
import 'package:orbit_core/src/domain/insights/insight_thresholds.dart';
import 'package:orbit_core/src/domain/interactions/interaction.dart';

/// Your usual rhythm with someone and where it stands now.
final class Rhythm {
  const Rhythm({
    required this.usualGapDays,
    required this.lastSeen,
    required this.daysSinceLast,
  });

  /// The middle of the gaps between days you met: one long break doesn't
  /// change it much.
  final int usualGapDays;
  final LocalDate lastSeen;
  final int daysSinceLast;

  /// "You usually meet every ~10 days; it's been 5 weeks" (D035): well
  /// past the usual gap, and long enough to matter.
  bool get isDrifting =>
      daysSinceLast >= usualGapDays * InsightThresholds.driftFactor &&
      daysSinceLast >= InsightThresholds.driftMinDays;

  @override
  String toString() =>
      'every ~$usualGapDays days, last $daysSinceLast days ago'
      '${isDrifting ? ', drifting' : ''}';
}

/// One person's rhythm, counted in days you met (two interactions on one
/// day are one meeting). Group interactions count: you saw them.
final class PersonRhythm {
  PersonRhythm._(this.personId, this.rhythm);

  /// [interactions] are this person's, in any order.
  factory PersonRhythm.of(
    String personId,
    List<Interaction> interactions, {
    required LocalDate today,
  }) {
    final days = {for (final i in interactions) i.moment.date}.toList()..sort();
    return PersonRhythm._(
      personId,
      Insight.of(
        count: days.length,
        minCount: InsightThresholds.rhythmMinInteractions,
        compute: () {
          final gaps = [
            for (var i = 1; i < days.length; i++)
              days[i - 1].daysUntil(days[i]),
          ]..sort();
          return Rhythm(
            usualGapDays: _median(gaps),
            lastSeen: days.last,
            daysSinceLast: days.last.daysUntil(today),
          );
        },
      ),
    );
  }

  final String personId;

  /// Counted in days met.
  final Insight<Rhythm> rhythm;

  static int _median(List<int> sorted) {
    final middle = sorted.length ~/ 2;
    return sorted.length.isOdd
        ? sorted[middle]
        : ((sorted[middle - 1] + sorted[middle]) / 2).round();
  }
}
