import 'package:orbit_core/src/domain/insights/insight_thresholds.dart';
import 'package:orbit_core/src/domain/insights/person_frequency.dart';
import 'package:orbit_core/src/domain/insights/person_rhythm.dart';
import 'package:orbit_core/src/domain/people/person.dart';

/// Someone to get in touch with, and the one reason why (vault: D057).
sealed class ReachOut {
  const ReachOut(this.person);

  final Person person;

  /// At most [InsightThresholds.reachOutMax] of [people], each once, with
  /// the first reason that fits:
  /// 1. drifting, longest gap first;
  /// 2. you'd like to be closer but met less than usual, the closest wish
  ///    first;
  /// 3. close, with nothing logged, closest first.
  ///
  /// [rhythms] are everyone's with something logged; [frequencyOf] counts
  /// over [InsightThresholds.wishRecentDays].
  static List<ReachOut> of(
    List<Person> people, {
    required List<PersonRhythm> rhythms,
    required PersonFrequency Function(Person person) frequencyOf,
  }) {
    final rhythmOf = {for (final r in rhythms) r.personId: r.rhythm.value};
    final drifting = <ReachOutDrifting>[];
    final seeingLess = <ReachOutSeeingLess>[];
    final notLogged = <ReachOutNotLogged>[];
    for (final person in people) {
      final rhythm = rhythmOf[person.id];
      if (rhythm != null && rhythm.isDrifting) {
        drifting.add(ReachOutDrifting(person, rhythm));
        continue;
      }
      if ((person.desiredCloseness?.value ?? 0) > person.closeness.value) {
        final frequency = frequencyOf(person);
        if (frequency.isLessThanUsual ?? false) {
          seeingLess.add(ReachOutSeeingLess(person, frequency));
          continue;
        }
      }
      // Everyone with something logged has a rhythm, known or not yet.
      if (!rhythmOf.containsKey(person.id) &&
          person.closeness.value >= InsightThresholds.closeFrom) {
        notLogged.add(ReachOutNotLogged(person));
      }
    }
    drifting.sort(
      (a, b) => b.rhythm.daysSinceLast.compareTo(a.rhythm.daysSinceLast),
    );
    seeingLess.sort(
      (a, b) =>
          b.person.desiredCloseness!.compareTo(a.person.desiredCloseness!),
    );
    notLogged.sort((a, b) => b.person.closeness.compareTo(a.person.closeness));
    return [
      ...drifting,
      ...seeingLess,
      ...notLogged,
    ].take(InsightThresholds.reachOutMax).toList();
  }
}

/// It's been much longer than usual.
final class ReachOutDrifting extends ReachOut {
  const ReachOutDrifting(super.person, this.rhythm);

  final Rhythm rhythm;
}

/// You'd like to be closer, but met less than usual lately.
final class ReachOutSeeingLess extends ReachOut {
  const ReachOutSeeingLess(super.person, this.frequency);

  final PersonFrequency frequency;
}

/// Close to you, with nothing logged yet.
final class ReachOutNotLogged extends ReachOut {
  const ReachOutNotLogged(super.person);
}
