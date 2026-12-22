import 'package:flutter_test/flutter_test.dart';
import 'package:orbit/application/people/people_watcher/people_watcher_cubit.dart';
import 'package:orbit_core/orbit_core.dart';
import 'package:orbit_core/testing.dart';

void main() {
  const friend = Tag(id: 'friend', kind: TagKind.role, label: 'friend');
  const colleague = Tag(
    id: 'colleague',
    kind: TagKind.role,
    label: 'colleague',
  );
  const kind = Tag(id: 'kind', kind: TagKind.trait, label: 'kind');
  // 12 December 2026, midday UTC.
  final clock = FakeClock(nowUtc: DateTime.utc(2026, 12, 12, 12));
  final created = DateTime.utc(2026);

  Person person(
    String id,
    String name,
    int closeness, {
    int? desired,
    List<Tag> tags = const [],
    bool archived = false,
  }) => Person(
    id: id,
    name: name,
    closeness: Score(closeness),
    desiredCloseness: desired == null ? null : Score(desired),
    createdAt: created,
    tags: tags,
    archivedAt: archived ? created : null,
  );

  LocalMoment daysAgo(int days) =>
      LocalMoment.fromLocal(DateTime(2026, 12, 12 - days, 10), Duration.zero);

  late FakeSettingsRepository settings;
  late FakeInteractionRepository interactions;
  late PeopleWatcherCubit cubit;

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  List<String> names() => [for (final p in cubit.state.visible) p.name];

  setUp(() async {
    settings = FakeSettingsRepository();
    interactions = FakeInteractionRepository(
      lastContacts: {'ben': daysAgo(3), 'cleo': daysAgo(20)},
    );
    final people = FakePersonRepository(
      people: [
        person('ben', 'Ben', 8, desired: 9, tags: [friend, kind]),
        person('cleo', 'cleo', 4, desired: 2, tags: [colleague]),
        person('ani', 'Ani', 6, desired: 6, tags: [friend]),
        person('old', 'Olga', 5, archived: true),
      ],
    );
    cubit = PeopleWatcherCubit(people, interactions, settings, clock);
    await cubit.start();
    await settle();
  });

  tearDown(() => cubit.close());

  test('lists everyone not archived, by name', () {
    expect(cubit.state.status, PeopleStatus.success);
    expect(names(), ['Ani', 'Ben', 'cleo']);
    expect(cubit.state.hasAnyone, isTrue);
  });

  test('search matches part of a name, any case', () {
    cubit.setQuery('  BE ');
    expect(names(), ['Ben']);
  });

  test('tags of one kind widen, different kinds narrow', () {
    cubit.setFilter(PeopleFilter(tags: {friend, colleague}));
    expect(names(), ['Ani', 'Ben', 'cleo']);

    cubit.setFilter(PeopleFilter(tags: {friend, colleague, kind}));
    expect(names(), ['Ben']);
  });

  test('closeness range and desired gap', () {
    cubit.setFilter(const PeopleFilter(minCloseness: 5, maxCloseness: 7));
    expect(names(), ['Ani']);

    cubit.setFilter(const PeopleFilter(desiredGap: DesiredGapFilter.closer));
    expect(names(), ['Ben']);
    cubit.setFilter(const PeopleFilter(desiredGap: DesiredGapFilter.distance));
    expect(names(), ['cleo']);
    cubit.setFilter(const PeopleFilter(desiredGap: DesiredGapFilter.content));
    expect(names(), ['Ani']);
  });

  test('last seen: "not in" options include people never met', () {
    cubit.setFilter(const PeopleFilter(lastSeen: LastSeenFilter.lastMonth));
    expect(names(), ['Ben', 'cleo']);

    cubit.setFilter(const PeopleFilter(lastSeen: LastSeenFilter.notInAMonth));
    expect(names(), ['Ani']);
    cubit.setFilter(const PeopleFilter(lastSeen: LastSeenFilter.never));
    expect(names(), ['Ani']);
  });

  test('the map: search and filters pick who stands out, archived aside', () {
    expect(cubit.state.standingOut, isNull);

    cubit.setQuery('e');
    expect(cubit.state.standingOut, {'ben', 'cleo'});
    cubit.setFilter(const PeopleFilter(desiredGap: DesiredGapFilter.closer));
    expect(cubit.state.standingOut, {'ben'});

    // The list shows only archived people; on the map that means nothing.
    cubit
      ..setQuery('')
      ..setFilter(const PeopleFilter(showArchived: true));
    expect(names(), ['Olga']);
    expect(cubit.state.standingOut, isNull);
  });

  test('archived people show on their own when asked', () {
    cubit.setFilter(const PeopleFilter(showArchived: true));
    expect(names(), ['Olga']);
    expect(cubit.state.filter.activeCount, 1);
  });

  test('sorts by closeness or last contact, and saves the choice', () async {
    cubit.setSort(PeopleSort.closeness);
    expect(names(), ['Ben', 'Ani', 'cleo']);

    cubit.setSort(PeopleSort.lastContact);
    expect(names(), ['Ben', 'cleo', 'Ani']);
    await settle();
    expect(settings.peopleSort, PeopleSort.lastContact);
  });

  test('opens with the saved sort, filters reset', () async {
    settings.peopleSort = PeopleSort.closeness;
    final again = PeopleWatcherCubit(
      FakePersonRepository(people: [person('a', 'A', 1), person('b', 'B', 9)]),
      interactions,
      settings,
      clock,
    );
    addTearDown(again.close);
    await again.start();
    await settle();
    expect(again.state.sort, PeopleSort.closeness);
    expect(again.state.filter.isEmpty, isTrue);
    expect([for (final p in again.state.visible) p.name], ['B', 'A']);
  });

  test('new contacts show up while watching', () async {
    interactions.setLastContact('ani', daysAgo(0));
    await settle();
    cubit.setSort(PeopleSort.lastContact);
    expect(names().first, 'Ani');
  });

  test('a failure can be retried', () async {
    final people = FakePersonRepository(people: [person('a', 'A', 5)])
      ..failWatch = const UnexpectedFailure('disk');
    final failing = PeopleWatcherCubit(people, interactions, settings, clock);
    addTearDown(failing.close);
    await failing.start();
    await settle();
    expect(failing.state.status, PeopleStatus.failure);

    people.failWatch = null;
    failing.retry();
    await settle();
    expect(failing.state.status, PeopleStatus.success);
  });

  test(
    'lately: the average of the latest three ratings, from two on',
    () async {
      Future<void> rated(String id, int day, int rating) => interactions.create(
        InteractionInput(
          moment: daysAgo(day),
          participantIds: {id},
          rating: Score(rating),
        ),
      );
      await rated('ben', 10, 2);
      await rated('ben', 5, 6);
      await rated('ben', 4, 8);
      await rated('ben', 3, 9);
      await rated('cleo', 2, 7);
      await settle();

      expect(cubit.state.latelyFor('ben'), Score(8), reason: '(9 + 8 + 6) / 3');
      expect(cubit.state.latelyFor('cleo'), isNull, reason: 'only one rating');
      expect(cubit.state.latelyFor('ani'), isNull);
    },
  );
}
