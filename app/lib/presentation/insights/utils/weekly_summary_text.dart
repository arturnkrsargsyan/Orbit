import 'package:orbit/presentation/core/utils/date_labels.dart';
import 'package:orbit/presentation/plans/utils/plan_labels.dart';
import 'package:orbit_core/orbit_core.dart';

/// A week in a few plain sentences, from fixed templates filled with your
/// numbers: no AI, nothing leaves the phone (vault: D014 Insight rules).
abstract final class WeeklySummaryText {
  /// Within this much of the week before reads "about the same".
  static const double _sameMood = 0.3;

  static List<String> sentences(
    WeeklySummary summary,
    Map<String, Person> people,
  ) {
    String name(String id) => people[id]?.name ?? 'someone';
    final sentences = <String>[];

    final mood = summary.mood;
    if (mood != null) {
      final average = mood.average.toStringAsFixed(1);
      final previous = summary.previousMood;
      final compared = previous == null
          ? ''
          : switch (mood.average - previous.average) {
              final d when d.abs() < _sameMood =>
                ', about the same as the week before',
              final d when d > 0 =>
                ', up from ${previous.average.toStringAsFixed(1)}',
              _ => ', down from ${previous.average.toStringAsFixed(1)}',
            };
      sentences.add(
        'Your mood averaged $average over ${_count(mood.count, 'mood')}'
        '$compared.',
      );
    }

    final best = summary.bestDay;
    final worst = summary.worstDay;
    if (best != null && worst != null) {
      sentences.add(
        '${_weekday(best)} was your best day; '
        '${_weekday(worst)} the hardest.',
      );
    }

    final count = summary.interactionCount;
    if (count > 0) {
      final seen = summary.peopleSeen;
      sentences.add(
        'You logged ${_count(count, 'interaction')} with '
        '${seen.length == 1 ? name(seen.single) : '${seen.length} people'}.',
      );
      final most = summary.mostSeen;
      if (most != null && seen.length > 1) {
        sentences.add('You saw ${name(most)} most.');
      }
      final bestTalk = summary.bestInteraction;
      if (bestTalk != null) {
        final names = [for (final id in bestTalk.participantIds) name(id)]
          ..sort();
        sentences.add(
          'The best one went ${bestTalk.rating!.value} of ${Score.max}, '
          'with ${PlanLabels.people(names)}.',
        );
      }
      final mistake = summary.topMistake;
      sentences.add(
        mistake == null
            ? 'No mistakes noted.'
            : 'You noted ${_count(summary.mistakeCount, 'mistake')}, '
                  'most often “${mistake.label}”.',
      );
    }

    if (summary.plansDone > 0) {
      sentences.add(
        'You followed through on ${_count(summary.plansDone, 'plan')}.',
      );
    }
    return sentences;
  }

  static String _count(int n, String noun) =>
      n == 1 ? '1 $noun' : '$n ${noun}s';

  static String _weekday(LocalDate date) =>
      DateLabels.weekdays[date.weekday - 1];
}
