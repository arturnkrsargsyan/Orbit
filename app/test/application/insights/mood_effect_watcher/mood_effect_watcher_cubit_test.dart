import 'package:flutter_test/flutter_test.dart';
import 'package:orbit/application/insights/mood_effect_watcher/mood_effect_watcher_cubit.dart';
import 'package:orbit_core/orbit_core.dart';
import 'package:orbit_core/testing.dart';

void main() {
  LocalMoment at(int day, int hour) =>
      LocalMoment.fromLocal(DateTime(2026, 12, day, hour), Duration.zero);

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  MoodEffect? effectOf(MoodEffectWatcherCubit cubit) =>
      cubit.state.whenOrNull(success: (effect) => effect);

  test('pairs moods around the person’s interactions, and keeps up', () async {
    final moods = FakeMoodRepository();
    final interactions = FakeInteractionRepository(moods: moods);
    final cubit = MoodEffectWatcherCubit(interactions, moods)..start('ani');
    addTearDown(cubit.close);
    await settle();
    expect(effectOf(cubit)!.count, 0);

    await moods.create(MoodInput(moment: at(10, 9), score: Score(4)));
    await interactions.create(
      InteractionInput(
        moment: at(10, 11),
        participantIds: {'ani'},
        moodAfter: MoodAfterInput(score: Score(7)),
      ),
    );
    await settle();
    expect(effectOf(cubit)!.count, 1);
    expect(effectOf(cubit)!.change, 3);

    // Another the same day: the moods already watched still apply.
    await moods.create(MoodInput(moment: at(10, 15), score: Score(6)));
    await interactions.create(
      InteractionInput(moment: at(10, 17), participantIds: {'ani'}),
    );
    await moods.create(MoodInput(moment: at(10, 19), score: Score(8)));
    await settle();
    expect(effectOf(cubit)!.count, 2);

    // Someone else's interaction doesn't count for Ani.
    await interactions.create(
      InteractionInput(moment: at(10, 16), participantIds: {'ben'}),
    );
    await settle();
    expect(effectOf(cubit)!.count, 2);
  });
}
