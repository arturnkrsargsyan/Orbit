import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:orbit/application/developer/sample_data_performer_cubit.dart';
import 'package:orbit_core/orbit_core.dart';
import 'package:orbit_core/testing.dart';

void main() {
  test('adds two weeks of moods, none in the future', () async {
    final clock = FakeClock(
      nowUtc: DateTime.utc(2026, 12, 12, 6),
      utcOffset: const Duration(hours: 4),
    );
    final tags = FakeTagRepository();
    final moods = FakeMoodRepository(tags: tags);
    final cubit = SampleDataPerformerCubit(
      moods,
      FakePersonRepository(tags: tags),
      FakeInteractionRepository(tags: tags),
      FakeRelationRepository(tags: tags),
      FakePlanRepository(),
      FakeDataResetRepository(),
      tags,
      clock,
      random: Random(1),
    );
    addTearDown(cubit.close);

    await cubit.addSampleMoods();

    final added = cubit.state.maybeWhen(
      success: (count, _) => count,
      orElse: () => -1,
    );
    expect(added, moods.entries.length);
    expect(added, greaterThan(SampleDataPerformerCubit.days));
    expect(
      moods.entries.every((m) => !m.moment.utc.isAfter(clock.nowUtc())),
      isTrue,
    );
    final days = moods.entries.map((m) => m.moment.date).toSet();
    expect(
      days.length,
      greaterThanOrEqualTo(SampleDataPerformerCubit.days - 1),
    );
    expect(tags.tags.every((t) => t.kind == TagKind.mood), isTrue);
  });

  test('adds people with tags of person kinds only', () async {
    final clock = FakeClock(nowUtc: DateTime.utc(2026, 12, 12, 6));
    final tags = FakeTagRepository();
    final people = FakePersonRepository(tags: tags, clock: clock);
    final cubit = SampleDataPerformerCubit(
      FakeMoodRepository(tags: tags),
      people,
      FakeInteractionRepository(tags: tags),
      FakeRelationRepository(tags: tags),
      FakePlanRepository(),
      FakeDataResetRepository(),
      tags,
      clock,
      random: Random(2),
    );
    addTearDown(cubit.close);

    await cubit.addSamplePeople();

    expect(people.people, hasLength(15));
    expect(
      cubit.state.maybeWhen(
        success: (count, what) => '$count $what',
        orElse: () => '',
      ),
      '15 people',
    );
    expect(
      tags.tags.every((t) => PersonInput.allowedTagKinds.contains(t.kind)),
      isTrue,
    );
  });

  test('adds interactions with your people, moods after included', () async {
    final clock = FakeClock(nowUtc: DateTime.utc(2026, 12, 12, 23));
    final tags = FakeTagRepository();
    final moods = FakeMoodRepository(tags: tags);
    final people = FakePersonRepository(tags: tags, clock: clock);
    final interactions = FakeInteractionRepository(tags: tags, moods: moods);
    final cubit = SampleDataPerformerCubit(
      moods,
      people,
      interactions,
      FakeRelationRepository(tags: tags),
      FakePlanRepository(),
      FakeDataResetRepository(),
      tags,
      clock,
      random: Random(3),
    );
    addTearDown(cubit.close);

    await cubit.addSampleInteractions();
    expect(cubit.state, const SampleDataPerformerState.needsPeople());

    await cubit.addSamplePeople();
    await cubit.addSampleInteractions();

    final added = interactions.interactions;
    expect(added, hasLength(SampleDataPerformerCubit.interactionCount));
    final ids = {for (final p in people.people) p.id};
    expect(added.every((i) => ids.containsAll(i.participantIds)), isTrue);
    expect(moods.entries.every((m) => m.interactionId != null), isTrue);
    expect(moods.entries, isNotEmpty);
  });

  test('adds connections between different people, each pair once', () async {
    final clock = FakeClock(nowUtc: DateTime.utc(2026, 12, 12, 12));
    final tags = FakeTagRepository();
    final people = FakePersonRepository(tags: tags, clock: clock);
    final relations = FakeRelationRepository(tags: tags);
    final cubit = SampleDataPerformerCubit(
      FakeMoodRepository(tags: tags),
      people,
      FakeInteractionRepository(tags: tags),
      relations,
      FakePlanRepository(),
      FakeDataResetRepository(),
      tags,
      clock,
      random: Random(4),
    );
    addTearDown(cubit.close);

    await cubit.addSampleConnections();
    expect(cubit.state, const SampleDataPerformerState.needsPeople());

    await cubit.addSamplePeople();
    await cubit.addSampleConnections();

    expect(
      relations.relations,
      hasLength(SampleDataPerformerCubit.connectionCount),
    );
    // Either way round is the same pair.
    final pairs = {
      for (final r in relations.relations)
        ([r.fromPersonId, r.toPersonId]..sort()).join('|'),
    };
    expect(pairs, hasLength(relations.relations.length));
    expect(
      relations.relations.every((r) => r.label.kind == TagKind.relation),
      isTrue,
    );
  });

  test(
    'adds plans of every kind, two of them ended, one on a birthday',
    () async {
      final clock = FakeClock(nowUtc: DateTime.utc(2026, 12, 12, 6));
      final tags = FakeTagRepository();
      final people = FakePersonRepository(
        tags: tags,
        clock: clock,
        people: [
          Person(
            id: 'ani',
            name: 'Ani',
            closeness: Score(5),
            createdAt: DateTime.utc(2026),
            birthday: PartialDate(day: 14, month: 3),
          ),
          Person(
            id: 'ben',
            name: 'Ben',
            closeness: Score(5),
            createdAt: DateTime.utc(2026),
          ),
        ],
      );
      final plans = FakePlanRepository(clock: clock);
      final cubit = SampleDataPerformerCubit(
        FakeMoodRepository(tags: tags),
        people,
        FakeInteractionRepository(tags: tags),
        FakeRelationRepository(tags: tags),
        plans,
        FakeDataResetRepository(),
        tags,
        clock,
        random: Random(4),
      );
      addTearDown(cubit.close);

      await cubit.addSamplePlans();

      expect(plans.plans, hasLength(SampleDataPerformerCubit.planCount));
      expect(plans.plans.where((p) => !p.isOpen), hasLength(2));
      expect(
        plans.plans.map((p) => p.when.kind).toSet(),
        PlanWhenKind.values.toSet(),
      );
      final surprise = plans.plans.singleWhere(
        (p) => p.title == 'Birthday surprise',
      );
      expect(surprise.when.date, LocalDate(2027, 3, 14));
      expect(surprise.personIds, contains('ani'));
    },
  );

  test('sample plans need people; clear all clears', () async {
    final tags = FakeTagRepository();
    final reset = FakeDataResetRepository();
    final cubit = SampleDataPerformerCubit(
      FakeMoodRepository(tags: tags),
      FakePersonRepository(tags: tags),
      FakeInteractionRepository(tags: tags),
      FakeRelationRepository(tags: tags),
      FakePlanRepository(),
      reset,
      tags,
      FakeClock(),
    );
    addTearDown(cubit.close);

    await cubit.addSamplePlans();
    expect(cubit.state, const SampleDataPerformerState.needsPeople());

    await cubit.clearAll();
    expect(cubit.state, const SampleDataPerformerState.cleared());
    expect(reset.clears, 1);
  });
}
