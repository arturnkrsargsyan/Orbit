import 'dart:async';

import 'package:orbit_core/orbit_core.dart';
import 'package:orbit_core/src/infrastructure/insights/insight_data_repository_impl.dart';
import 'package:orbit_core/testing.dart';
import 'package:test/test.dart';

void main() {
  late FakeMoodRepository moods;
  late FakeInteractionRepository interactions;
  late FakePersonRepository people;
  late FakePlanRepository plans;
  late InsightDataRepositoryImpl repository;

  setUp(() {
    final tags = FakeTagRepository();
    moods = FakeMoodRepository(tags: tags);
    interactions = FakeInteractionRepository(tags: tags, moods: moods);
    people = FakePersonRepository(tags: tags);
    plans = FakePlanRepository();
    repository = InsightDataRepositoryImpl(moods, interactions, people, plans);
  });

  final moment = LocalMoment(
    utc: DateTime.utc(2026, 12, 12),
    offset: Duration.zero,
  );

  test('one snapshot, again on every change', () async {
    final queue = StreamIterator(
      repository.watch().map(
        (result) => result.getOrElse((f) => throw StateError('$f')),
      ),
    );
    // A change may come through more than one source (interactions watch
    // moods too), so wait for the snapshot that shows it.
    Future<InsightData> until(bool Function(InsightData) shows) async {
      while (await queue.moveNext()) {
        if (shows(queue.current)) return queue.current;
      }
      throw StateError('Stream ended');
    }

    expect((await until((_) => true)).moods, isEmpty);

    await moods.create(MoodInput(moment: moment, score: Score(6)));
    final withMood = await until((d) => d.moods.isNotEmpty);
    expect(withMood.moods.single.score, Score(6));

    final ani = (await people.create(
      PersonInput(name: 'Ani', closeness: Score(5)),
    )).getOrElse((f) => throw StateError('$f'));
    final withAni = await until((d) => d.people.isNotEmpty);
    expect(withAni.people.keys, [ani.id]);
    expect(withAni.moods, hasLength(1));

    await queue.cancel();
  });

  test('a failure in any part fails the snapshot', () async {
    people.failWatch = const UnexpectedFailure('disk');
    final first = await repository.watch().first;
    expect(first.isLeft(), isTrue);
  });
}
