import 'package:flutter_test/flutter_test.dart';
import 'package:orbit/application/insights/insights_watcher/insights_watcher_cubit.dart';
import 'package:orbit_core/orbit_core.dart';
import 'package:orbit_core/src/infrastructure/insights/insight_data_repository_impl.dart';
import 'package:orbit_core/testing.dart';

void main() {
  Person person(String id, int closeness) => Person(
    id: id,
    name: id,
    closeness: Score(closeness),
    createdAt: DateTime.utc(2026),
  );

  test('builds the report, and again with another closeness filter', () async {
    final clock = FakeClock(nowUtc: DateTime.utc(2026, 12, 12, 12));
    final tags = FakeTagRepository();
    final moods = FakeMoodRepository(tags: tags);
    final cubit = InsightsWatcherCubit(
      InsightDataRepositoryImpl(
        moods,
        FakeInteractionRepository(tags: tags, moods: moods),
        FakePersonRepository(
          tags: tags,
          people: [person('ani', 8), person('ben', 5)],
        ),
        FakePlanRepository(),
      ),
      clock,
    )..start();
    addTearDown(cubit.close);

    final ready = await cubit.stream.firstWhere(
      (s) => s.status == InsightsStatus.success,
    );
    expect(ready.report!.neverLogged.map((p) => p.id), ['ani']);
    expect(ready.report!.today, LocalDate(2026, 12, 12));

    cubit.setNeverLoggedMinCloseness(5);
    expect(cubit.state.neverLoggedMinCloseness, 5);
    expect(cubit.state.report!.neverLogged.map((p) => p.id), ['ani', 'ben']);
  });
}
