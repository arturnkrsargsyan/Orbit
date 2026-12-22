import 'package:flutter_test/flutter_test.dart';
import 'package:orbit/presentation/insights/utils/insight_texts.dart';
import 'package:orbit/presentation/people/utils/insight_labels.dart';
import 'package:orbit_core/orbit_core.dart';

void main() {
  LocalMoment at(int day, int hour) =>
      LocalMoment.fromLocal(DateTime(2026, 12, day, hour), Duration.zero);

  /// Evening interactions on three days, each with a mood after. Midday
  /// moods are too far off to be "before", but make for a usual mood.
  MoodEffect effect({required bool withMoodBefore}) => MoodEffect.of(
    [
      for (final day in [20, 21, 22])
        Interaction(
          id: 'i$day',
          moment: at(day, 20),
          type: InteractionType.inPerson,
          participantIds: {'ani', if (day == 20) 'ben'},
          moodAfter: MoodEntry(
            id: 'after$day',
            moment: at(day, 20),
            score: Score(8),
            interactionId: 'i$day',
          ),
        ),
    ],
    [
      for (var day = 1; day <= 22; day++)
        MoodEntry(id: 'midday$day', moment: at(day, 12), score: Score(5)),
      for (final day in withMoodBefore ? [20, 21, 22] : [20])
        MoodEntry(id: 'before$day', moment: at(day, 19), score: Score(6)),
    ],
  );

  test('says how many were compared with your usual mood', () {
    final some = effect(withMoodBefore: false);
    expect(
      InsightTexts.effectBasis(some),
      'Based on 3 interactions · 1 in a group · '
      '2 of 3 compared with your usual mood',
    );
    expect(
      InsightLabels.effectBasis(some),
      'All time · based on 3 interactions · 1 in a group · '
      '2 of 3 compared with your usual mood',
    );
  });

  test('and nothing when each had a mood before', () {
    expect(
      InsightTexts.effectBasis(effect(withMoodBefore: true)),
      'Based on 3 interactions · 1 in a group',
    );
  });
}
