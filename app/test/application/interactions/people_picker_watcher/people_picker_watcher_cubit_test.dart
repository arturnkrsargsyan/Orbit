import 'package:flutter_test/flutter_test.dart';
import 'package:orbit/application/interactions/people_picker_watcher/people_picker_watcher_cubit.dart';
import 'package:orbit_core/orbit_core.dart';
import 'package:orbit_core/testing.dart';

void main() {
  final created = DateTime.utc(2026);
  Person person(String id, int closeness, {bool archived = false}) => Person(
    id: id,
    name: id,
    closeness: Score(closeness),
    createdAt: created,
    archivedAt: archived ? created : null,
  );
  LocalMoment day(int d) =>
      LocalMoment.fromLocal(DateTime(2026, 12, d, 12), Duration.zero);

  late PeoplePickerWatcherCubit cubit;

  setUp(() async {
    final people = FakePersonRepository(
      people: [
        person('Ani', 3),
        person('Ben', 9),
        person('Cleo', 6),
        for (var i = 0; i < 6; i++) person('Extra $i', 1),
        person('Olga', 8, archived: true),
      ],
    );
    final interactions = FakeInteractionRepository(
      lastContacts: {'Cleo': day(10), 'Ani': day(11), 'Olga': day(12)},
    );
    cubit = PeoplePickerWatcherCubit(people, interactions)..start();
    await Future<void>.delayed(Duration.zero);
  });

  tearDown(() => cubit.close());

  List<String> ids(List<Person> people) => [for (final p in people) p.id];

  test('chips: most recent first, then closest; archived left out', () {
    final chips = ids(cubit.state.chips(const {}));
    expect(chips, hasLength(PeoplePickerWatcherState.chipCount));
    expect(chips.take(3), ['Ani', 'Cleo', 'Ben']);
    expect(chips, isNot(contains('Olga')));
  });

  test('a pick from search stays visible as a chip, even archived', () {
    final chips = ids(cubit.state.chips(const {'Olga', 'Extra 5'}));
    expect(chips, containsAll(['Olga', 'Extra 5']));
  });

  test('search finds archived people last; an exact name is known', () {
    expect(ids(cubit.state.search('')), isNot(contains('Olga')));
    expect(ids(cubit.state.search('l')), ['Cleo', 'Olga']);
    expect(cubit.state.hasName(' ani '), isTrue);
    expect(cubit.state.hasName('An'), isFalse);
  });
}
