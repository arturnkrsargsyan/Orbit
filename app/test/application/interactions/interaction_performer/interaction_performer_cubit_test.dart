import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit/application/interactions/interaction_form_holder/interaction_form_holder_cubit.dart';
import 'package:orbit/application/interactions/interaction_performer/interaction_performer_cubit.dart';
import 'package:orbit_core/orbit_core.dart';
import 'package:orbit_core/testing.dart';

void main() {
  late FakeMoodRepository moods;
  late FakeInteractionRepository interactions;
  final moment = LocalMoment.fromLocal(
    DateTime(2026, 12, 12, 9),
    Duration.zero,
  );
  final form = InteractionFormHolderState(
    moment: moment,
    participantIds: const {'ani'},
    rating: Score(7),
    showsMoodAfter: true,
    moodScore: Score(6),
  );

  setUp(() {
    moods = FakeMoodRepository();
    interactions = FakeInteractionRepository(moods: moods);
  });

  blocTest<InteractionPerformerCubit, InteractionPerformerState>(
    'save creates the interaction and its mood after',
    build: () => InteractionPerformerCubit(interactions),
    act: (cubit) => cubit.save(form),
    expect: () => [
      const InteractionPerformerState.inProgress(),
      isA<InteractionPerformerState>().having(
        (s) => s.whenOrNull(saved: (i) => i.moodAfter?.score),
        'mood after',
        Score(6),
      ),
    ],
    verify: (_) => expect(moods.entries.single.interactionId, 'interaction-1'),
  );

  blocTest<InteractionPerformerCubit, InteractionPerformerState>(
    'save updates when editing',
    setUp: () => interactions.create(form.toInput()!),
    build: () => InteractionPerformerCubit(interactions),
    act: (cubit) =>
        cubit.save(form.copyWith(editingId: 'interaction-1', rating: Score(3))),
    skip: 1,
    expect: () => [isA<InteractionPerformerState>()],
    verify: (_) {
      expect(interactions.interactions.single.rating, Score(3));
      expect(moods.entries, hasLength(1), reason: 'the same mood, edited');
    },
  );

  blocTest<InteractionPerformerCubit, InteractionPerformerState>(
    'nothing happens without anyone picked',
    build: () => InteractionPerformerCubit(interactions),
    act: (cubit) => cubit.save(form.copyWith(participantIds: const {})),
    expect: () => <InteractionPerformerState>[],
  );

  blocTest<InteractionPerformerCubit, InteractionPerformerState>(
    'delete keeps the mood after, unlinked',
    setUp: () => interactions.create(form.toInput()!),
    build: () => InteractionPerformerCubit(interactions),
    act: (cubit) => cubit.delete('interaction-1'),
    expect: () => [
      const InteractionPerformerState.inProgress(),
      const InteractionPerformerState.deleted(),
    ],
    verify: (_) {
      expect(interactions.interactions, isEmpty);
      expect(moods.entries.single.interactionId, isNull);
    },
  );

  blocTest<InteractionPerformerCubit, InteractionPerformerState>(
    'a failed save explains itself',
    setUp: () => interactions.failNextWrite = const UnexpectedFailure('disk'),
    build: () => InteractionPerformerCubit(interactions),
    act: (cubit) => cubit.save(form),
    expect: () => [
      const InteractionPerformerState.inProgress(),
      const InteractionPerformerState.failure(
        message: 'Couldn’t save. Please try again.',
      ),
    ],
  );
}
