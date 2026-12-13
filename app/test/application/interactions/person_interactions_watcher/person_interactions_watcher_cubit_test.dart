import 'package:flutter_test/flutter_test.dart';
import 'package:orbit/application/interactions/person_interactions_watcher/person_interactions_watcher_cubit.dart';
import 'package:orbit_core/orbit_core.dart';
import 'package:orbit_core/testing.dart';

void main() {
  test('newest first, the latest five as recent, with names', () async {
    final people = FakePersonRepository(
      people: [
        Person(
          id: 'ani',
          name: 'Ani',
          closeness: Score(5),
          createdAt: DateTime.utc(2026),
        ),
      ],
    );
    final interactions = FakeInteractionRepository();
    for (var day = 1; day <= 7; day++) {
      await interactions.create(
        InteractionInput(
          moment: LocalMoment.fromLocal(DateTime(2026, 12, day), Duration.zero),
          participantIds: {'ani'},
        ),
      );
    }
    await interactions.create(
      InteractionInput(
        moment: LocalMoment.fromLocal(DateTime(2026, 12, 8), Duration.zero),
        participantIds: {'ben'},
      ),
    );
    final cubit = PersonInteractionsWatcherCubit(interactions, people)
      ..start('ani');
    addTearDown(cubit.close);
    await Future<void>.delayed(Duration.zero);

    expect(cubit.state.status, PersonInteractionsStatus.success);
    expect(cubit.state.interactions, hasLength(7));
    expect(
      [for (final i in cubit.state.recent) i.moment.date.day],
      [7, 6, 5, 4, 3],
    );
    expect(cubit.state.people['ani']!.name, 'Ani');
  });
}
