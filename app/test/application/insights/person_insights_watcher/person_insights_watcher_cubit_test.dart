import 'package:flutter_test/flutter_test.dart';
import 'package:orbit/application/insights/person_insights_watcher/person_insights_watcher_cubit.dart';
import 'package:orbit_core/orbit_core.dart';
import 'package:orbit_core/src/infrastructure/insights/insight_data_repository_impl.dart';
import 'package:orbit_core/testing.dart';

void main() {
  test(
    'one person’s effect and rhythm, from their interactions only',
    () async {
      final tags = FakeTagRepository();
      final moods = FakeMoodRepository(tags: tags);
      final interactions = FakeInteractionRepository(tags: tags, moods: moods);
      LocalMoment at(int day, int hour) =>
          LocalMoment.fromLocal(DateTime(2026, 12, day, hour), Duration.zero);
      for (final day in [1, 4, 7, 10]) {
        await moods.create(MoodInput(moment: at(day, 11), score: Score(5)));
        await interactions.create(
          InteractionInput(moment: at(day, 12), participantIds: {'ani'}),
        );
        await moods.create(MoodInput(moment: at(day, 13), score: Score(7)));
      }
      await interactions.create(
        InteractionInput(moment: at(11, 12), participantIds: {'ben'}),
      );

      final cubit = PersonInsightsWatcherCubit(
        InsightDataRepositoryImpl(
          moods,
          interactions,
          FakePersonRepository(tags: tags),
          FakePlanRepository(),
        ),
        FakeClock(nowUtc: DateTime.utc(2026, 12, 12, 12)),
      )..start('ani');
      addTearDown(cubit.close);

      final state = await cubit.stream.firstWhere(
        (s) => s.maybeWhen(success: (_, _) => true, orElse: () => false),
      );
      state.maybeWhen(
        success: (effect, rhythm) {
          expect(effect.mood.value!.count, 4);
          expect(effect.mood.value!.change, 2);
          expect(rhythm.rhythm.value!.usualGapDays, 3);
          expect(rhythm.rhythm.value!.daysSinceLast, 2);
        },
        orElse: () => fail('no success'),
      );
    },
  );
}
