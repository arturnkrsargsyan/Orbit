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
      tags,
      clock,
      random: Random(1),
    );
    addTearDown(cubit.close);

    await cubit.addSampleMoods();

    final added = cubit.state.maybeWhen(
      success: (count) => count,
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
}
