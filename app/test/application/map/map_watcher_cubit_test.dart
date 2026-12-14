import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:orbit/application/map/map_layout_runner.dart';
import 'package:orbit/application/map/map_watcher/map_watcher_cubit.dart';
import 'package:orbit_core/orbit_core.dart';
import 'package:orbit_core/src/infrastructure/insights/insight_data_repository_impl.dart';
import 'package:orbit_core/testing.dart';

import '../../helpers/pump_orbit_app.dart';

/// Holds each layout until the test lets it finish.
class _HeldRunner extends MapLayoutRunner {
  final List<Completer<void>> holds = [];

  @override
  Future<MapLayout> run(PeopleMap map) async {
    final hold = Completer<void>();
    holds.add(hold);
    await hold.future;
    return MapLayout.of(map);
  }
}

/// Lets queued stream events and futures run.
Future<void> _settle() async {
  for (var i = 0; i < 20; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  Person person(String id, int closeness) => Person(
    id: id,
    name: id,
    closeness: Score(closeness),
    createdAt: DateTime.utc(2026),
  );

  late FakeTagRepository tags;
  late FakeRelationRepository relations;
  late MapWatcherCubit cubit;

  setUp(() {
    tags = FakeTagRepository();
    final moods = FakeMoodRepository(tags: tags);
    relations = FakeRelationRepository(tags: tags);
    cubit = MapWatcherCubit(
      InsightDataRepositoryImpl(
        moods,
        FakeInteractionRepository(tags: tags, moods: moods),
        FakePersonRepository(
          tags: tags,
          people: [person('ani', 8), person('ben', 5), person('cat', 3)],
        ),
        FakePlanRepository(),
      ),
      relations,
      const InlineMapLayoutRunner(),
      FakeClock(nowUtc: DateTime.utc(2026, 12, 12, 12)),
    );
    addTearDown(cubit.close);
  });

  test('the map and its layout arrive together', () async {
    cubit.start();
    final ready = await cubit.stream.firstWhere(
      (s) => s.status == MapStatus.success,
    );
    expect(ready.map!.people.map((p) => p.id), ['ani', 'ben', 'cat']);
    expect(ready.layout!.spots.keys, unorderedEquals(['ani', 'ben', 'cat']));
    expect(ready.map!.groups, isEmpty);
  });

  test('a new relation groups the pair', () async {
    cubit.start();
    await cubit.stream.firstWhere((s) => s.status == MapStatus.success);
    final label = (await tags.findOrCreate(
      TagKind.relation,
      'friend',
    )).getOrElse((f) => throw StateError(f.message));
    await relations.create(
      RelationInput(
        fromPersonId: 'ani',
        toPersonId: 'ben',
        labelTagId: label.id,
      ),
    );
    final grouped = await cubit.stream.firstWhere(
      (s) => s.map!.groups.isNotEmpty,
    );
    expect(grouped.map!.groups.single.personIds, ['ani', 'ben']);
    expect(grouped.layout!.groups.keys, ['ani']);
  });

  test('a failing read says so', () async {
    relations.failWatch = const UnexpectedFailure('disk');
    cubit.start();
    final failed = await cubit.stream.firstWhere(
      (s) => s.status == MapStatus.failure,
    );
    expect(failed.map, isNull);
  });

  test(
    'changes during a layout wait, then lay out once with the newest',
    () async {
      final moods = FakeMoodRepository(tags: tags);
      final runner = _HeldRunner();
      final held = MapWatcherCubit(
        InsightDataRepositoryImpl(
          moods,
          FakeInteractionRepository(tags: tags, moods: moods),
          FakePersonRepository(
            tags: tags,
            people: [person('ani', 8), person('ben', 5), person('cat', 3)],
          ),
          FakePlanRepository(),
        ),
        relations,
        runner,
        FakeClock(nowUtc: DateTime.utc(2026, 12, 12, 12)),
      );
      addTearDown(held.close);
      final shown = <MapWatcherState>[];
      final listening = held.stream.listen(shown.add);
      addTearDown(listening.cancel);

      held.start();
      await _settle();
      expect(runner.holds, hasLength(1));

      final label = (await tags.findOrCreate(
        TagKind.relation,
        'friend',
      )).getOrElse((f) => throw StateError(f.message));
      for (final (from, to) in [
        ('ani', 'ben'),
        ('ben', 'cat'),
        ('ani', 'cat'),
      ]) {
        await relations.create(
          RelationInput(
            fromPersonId: from,
            toPersonId: to,
            labelTagId: label.id,
          ),
        );
      }
      await _settle();
      // Three changes, still one layout running.
      expect(runner.holds, hasLength(1));

      runner.holds.single.complete();
      await _settle();
      // The old layout isn't shown; one more runs for all three.
      expect(shown, isEmpty);
      expect(runner.holds, hasLength(2));

      runner.holds.last.complete();
      await _settle();
      expect(shown.single.map!.links, hasLength(3));
    },
  );
}
