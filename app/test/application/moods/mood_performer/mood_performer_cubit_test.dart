import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit/application/moods/mood_form_holder/mood_form_holder_cubit.dart';
import 'package:orbit/application/moods/mood_performer/mood_performer_cubit.dart';
import 'package:orbit_core/orbit_core.dart';
import 'package:orbit_core/testing.dart';

void main() {
  final moment = LocalMoment.fromLocal(
    DateTime(2026, 12, 12, 9),
    const Duration(hours: 4),
  );
  late FakeMoodRepository moods;

  setUp(() => moods = FakeMoodRepository());

  blocTest<MoodPerformerCubit, MoodPerformerState>(
    'save creates a new mood',
    build: () => MoodPerformerCubit(moods),
    act: (cubit) => cubit.save(
      MoodFormHolderState(moment: moment, score: Score(7), note: ' good '),
    ),
    expect: () => [
      const MoodPerformerState.inProgress(),
      isA<MoodPerformerState>().having(
        (s) => s.whenOrNull(saved: (entry) => entry.score),
        'saved score',
        Score(7),
      ),
    ],
    verify: (_) => expect(moods.entries.single.note, 'good'),
  );

  blocTest<MoodPerformerCubit, MoodPerformerState>(
    'save updates when editing',
    setUp: () => moods.create(MoodInput(moment: moment, score: Score(3))),
    build: () => MoodPerformerCubit(moods),
    act: (cubit) => cubit.save(
      MoodFormHolderState(moment: moment, score: Score(8), editingId: 'mood-1'),
    ),
    skip: 1,
    expect: () => [isA<MoodPerformerState>()],
    verify: (_) => expect(moods.entries.single.score, Score(8)),
  );

  blocTest<MoodPerformerCubit, MoodPerformerState>(
    'save without a score does nothing',
    build: () => MoodPerformerCubit(moods),
    act: (cubit) => cubit.save(MoodFormHolderState(moment: moment)),
    expect: () => <MoodPerformerState>[],
  );

  blocTest<MoodPerformerCubit, MoodPerformerState>(
    'a failed save explains itself',
    setUp: () => moods.failNextWrite = const UnexpectedFailure('disk'),
    build: () => MoodPerformerCubit(moods),
    act: (cubit) =>
        cubit.save(MoodFormHolderState(moment: moment, score: Score(5))),
    expect: () => [
      const MoodPerformerState.inProgress(),
      const MoodPerformerState.failure(
        message: 'Couldn’t save this mood. Please try again.',
      ),
    ],
  );

  blocTest<MoodPerformerCubit, MoodPerformerState>(
    'delete removes the mood',
    setUp: () => moods.create(MoodInput(moment: moment, score: Score(3))),
    build: () => MoodPerformerCubit(moods),
    act: (cubit) => cubit.delete('mood-1'),
    expect: () => [
      const MoodPerformerState.inProgress(),
      const MoodPerformerState.deleted(),
    ],
    verify: (_) => expect(moods.entries, isEmpty),
  );
}
