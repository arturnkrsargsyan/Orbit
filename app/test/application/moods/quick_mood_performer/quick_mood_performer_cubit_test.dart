import 'package:flutter_test/flutter_test.dart';
import 'package:orbit/application/moods/quick_mood_performer/quick_mood_performer_cubit.dart';
import 'package:orbit_core/orbit_core.dart';
import 'package:orbit_core/testing.dart';

void main() {
  const offset = Duration(hours: 4);
  late FakeClock clock;
  late FakeTagRepository tags;
  late FakeMoodRepository moods;
  late FakeInteractionRepository interactions;
  late QuickMoodPerformerCubit cubit;

  setUp(() {
    // 15:30 on 12 December 2026 at UTC+4.
    clock = FakeClock(
      nowUtc: DateTime.utc(2026, 12, 12, 11, 30),
      utcOffset: offset,
    );
    tags = FakeTagRepository();
    moods = FakeMoodRepository(tags: tags);
    interactions = FakeInteractionRepository(tags: tags, moods: moods);
    cubit = QuickMoodPerformerCubit(moods, clock);
  });
  tearDown(() => cubit.close());

  /// Lets the watched mood reach the cubit.
  Future<void> settle() => Future<void>.delayed(Duration.zero);

  test('a tap saves the mood at the time of the tap', () async {
    await cubit.pick(Score(7));
    final mood = moods.entries.single;
    expect(mood.score, Score(7));
    expect(mood.moment, LocalMoment.now(clock));
    expect(cubit.state.saved?.id, mood.id);
  });

  test('two quick taps end up as one mood, the second number', () async {
    await Future.wait([cubit.pick(Score(7)), cubit.pick(Score(8))]);
    expect(moods.entries.single.score, Score(8));
    expect(cubit.state.saved?.score, Score(8));
  });

  test('a correction keeps the time and the details added since', () async {
    await cubit.pick(Score(7));
    final first = moods.entries.single;
    final calm = (await tags.findOrCreate(
      TagKind.mood,
      'calm',
    )).getOrElse((f) => throw StateError('$f'));
    await moods.update(
      first.id,
      MoodInput(
        moment: first.moment,
        score: Score(7),
        note: 'Tea',
        tagIds: {calm.id},
      ),
    );
    await settle();
    clock.advance(const Duration(seconds: 30));
    await cubit.pick(Score(6));

    final mood = moods.entries.single;
    expect(mood.score, Score(6));
    expect(mood.moment, first.moment);
    expect(mood.note, 'Tea');
    expect(mood.tags.single.label, 'calm');
  });

  // A widget test for its fake time: nobody waits a real minute.
  testWidgets('after a minute the line goes and a tap is a new mood', (
    tester,
  ) async {
    // Its own cubit: one from setUp would be closed outside the fake time.
    final cubit = QuickMoodPerformerCubit(moods, clock);
    await cubit.pick(Score(7));
    await tester.pump(const Duration(seconds: 59));
    expect(cubit.state.saved, isNotNull);
    await tester.pump(const Duration(seconds: 1));
    expect(cubit.state.saved, isNull);
    await cubit.pick(Score(4));
    expect(moods.entries.map((m) => m.score.value), [7, 4]);
    await cubit.close();
  });

  test('also when the phone slept and the timer stood still', () async {
    await cubit.pick(Score(7));
    clock.advance(const Duration(minutes: 5));
    await cubit.pick(Score(4));
    expect(moods.entries.map((m) => m.score.value), [7, 4]);
  });

  test('undo deletes it', () async {
    await cubit.pick(Score(7));
    await cubit.undo();
    expect(moods.entries, isEmpty);
    expect(cubit.state.saved, isNull);
  });

  test('once forgotten, the next tap is a new mood', () async {
    await cubit.pick(Score(7));
    cubit.forget();
    await cubit.undo();
    await cubit.pick(Score(7));
    expect(moods.entries, hasLength(2));
  });

  test('deleted elsewhere, or now an interaction’s: let go of', () async {
    await cubit.pick(Score(7));
    await moods.delete(moods.entries.single.id);
    await settle();
    expect(cubit.state.saved, isNull);

    await cubit.pick(Score(7));
    await interactions.create(
      InteractionInput(
        moment: LocalMoment.now(clock),
        participantIds: {'ani'},
        moodAfter: MoodAfterInput.existing(moods.entries.single.id),
      ),
    );
    await settle();
    expect(cubit.state.saved, isNull);
    await cubit.pick(Score(3));
    expect(moods.entries.map((m) => m.score.value), [7, 3]);
  });

  test('a failed save says so and keeps nothing', () async {
    moods.failNextWrite = const ValidationFailure('no');
    await cubit.pick(Score(7));
    expect(cubit.state.failure, isNotNull);
    expect(cubit.state.saved, isNull);
    await cubit.pick(Score(7));
    expect(cubit.state.failure, isNull);
    expect(moods.entries, hasLength(1));
  });
}
