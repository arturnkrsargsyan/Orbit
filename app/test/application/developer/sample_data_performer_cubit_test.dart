import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:orbit/application/developer/sample_data_performer_cubit.dart';
import 'package:orbit/application/developer/sample_options.dart';
import 'package:orbit_core/orbit_core.dart';
import 'package:orbit_core/testing.dart';

/// The fakes a [SampleDataPerformerCubit] writes to.
final class _World {
  _World({int seed = 1}) {
    moods = FakeMoodRepository(tags: tags);
    people = FakePersonRepository(tags: tags, clock: clock);
    interactions = FakeInteractionRepository(tags: tags, moods: moods);
    relations = FakeRelationRepository(tags: tags);
    // How much there was when it cleared: the clear comes first.
    reset = FakeDataResetRepository(
      onClear: () => atClear = people.people.length + moods.entries.length,
    );
    cubit = SampleDataPerformerCubit(
      moods,
      people,
      interactions,
      relations,
      plans,
      reset,
      tags,
      clock,
      random: Random(seed),
    );
  }

  /// 18:00 local: most of today's moods are in the past.
  final clock = FakeClock(
    nowUtc: DateTime.utc(2026, 12, 12, 14),
    utcOffset: const Duration(hours: 4),
  );
  final tags = FakeTagRepository();
  final plans = FakePlanRepository();
  late final FakeMoodRepository moods;
  late final FakePersonRepository people;
  late final FakeInteractionRepository interactions;
  late final FakeRelationRepository relations;
  late final FakeDataResetRepository reset;
  late final SampleDataPerformerCubit cubit;
  int? atClear;
}

void main() {
  test('clears first, then adds what the options say', () async {
    final world = _World();
    addTearDown(world.cubit.close);

    await world.cubit.generate(
      const SampleOptions(
        span: SampleSpan.month,
        minMoodsADay: 3,
        maxMoodsADay: 3,
        people: 4,
      ),
    );

    expect(world.reset.clears, 1);
    expect(world.atClear, 0);
    expect(world.people.people, hasLength(4));
    expect(
      world.tags.tags
          .where((t) => PersonInput.allowedTagKinds.contains(t.kind))
          .isNotEmpty,
      isTrue,
    );
    final now = world.clock.nowUtc();
    expect(
      world.moods.entries.every((m) => !m.moment.utc.isAfter(now)),
      isTrue,
    );
    // Every day of the month has moods: 3 a day, before and after aside.
    final days = {for (final m in world.moods.entries) m.moment.date};
    expect(days, hasLength(SampleSpan.month.days));
    // 30 days at 3 a week: about 13, none in the future.
    expect(world.interactions.interactions, isNotEmpty);
    expect(
      world.interactions.interactions.length,
      lessThanOrEqualTo((SampleSpan.month.days / 7 * 3).round()),
    );
    expect(world.relations.relations, isNotEmpty);
    expect(world.plans.plans, hasLength(SampleDataPerformerCubit.planCount));
    expect(
      world.cubit.state.maybeWhen(
        generated: (summary) => summary,
        orElse: () => '',
      ),
      contains('4 people'),
    );
  });

  test('random days leave some days without moods', () async {
    final world = _World(seed: 3);
    addTearDown(world.cubit.close);

    await world.cubit.generate(
      const SampleOptions(
        span: SampleSpan.threeMonths,
        moodDays: SampleMoodDays.random,
        minMoodsADay: 1,
        maxMoodsADay: 1,
        people: 2,
        interactionsAWeek: 1,
      ),
    );

    final days = {for (final m in world.moods.entries) m.moment.date};
    expect(days.length, lessThan(SampleSpan.threeMonths.days));
    expect(days.length, greaterThan(SampleSpan.threeMonths.days ~/ 2));
  });

  test('a failed clear adds nothing; clear all clears', () async {
    final world = _World();
    addTearDown(world.cubit.close);

    world.reset.failNext = const UnexpectedFailure('disk');
    await world.cubit.generate(const SampleOptions());
    expect(world.cubit.state, const SampleDataPerformerState.failure());
    expect(world.people.people, isEmpty);
    expect(world.moods.entries, isEmpty);

    await world.cubit.clearAll();
    expect(world.cubit.state, const SampleDataPerformerState.cleared());
    expect(world.reset.clears, 1);
  });

  test(
    '200 people: all different, most in circles, some on their own',
    () async {
      final world = _World(seed: 5);
      addTearDown(world.cubit.close);

      await world.cubit.generate(
        const SampleOptions(
          span: SampleSpan.month,
          minMoodsADay: 1,
          maxMoodsADay: 1,
          people: SampleOptions.mostPeople,
          interactionsAWeek: 1,
        ),
      );

      final people = world.people.people;
      expect(people, hasLength(SampleOptions.mostPeople));
      expect({for (final p in people) p.name}, hasLength(people.length));

      final relations = world.relations.relations;
      final connected = {
        for (final r in relations) ...[r.fromPersonId, r.toPersonId],
      };
      // About 70% in circles.
      expect(connected.length, inInclusiveRange(120, 160));
      final groups = MapGroup.findAll({
        for (final p in people) p.id,
      }, relations);
      // Circles of 3–8, with a few joined across: islands, not one blob.
      expect(groups.length, greaterThan(15));
      expect(
        groups.map((g) => g.personIds.length).reduce(max),
        lessThan(30),
      );
    },
  );
}
