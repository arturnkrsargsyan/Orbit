import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/ui/widgets/sliding_segments.dart';
import 'package:orbit/presentation/home_shell/widgets/home_tab.dart';
import 'package:orbit_core/orbit_core.dart';
import 'package:orbit_core/testing.dart';

import '../../helpers/home_tabs.dart';
import '../../helpers/pump_orbit_app.dart';

/// Saturday 12 December 2026, noon UTC.
final DateTime insightsNow = DateTime.utc(2026, 12, 12, 12);

LocalMoment daysAgo(int days, {int hour = 12}) =>
    LocalMoment.fromLocal(DateTime(2026, 12, 12 - days, hour), Duration.zero);

Person testPerson(String name, {int closeness = 5, int? desired}) => Person(
  id: name.toLowerCase(),
  name: name,
  closeness: Score(closeness),
  desiredCloseness: desired == null ? null : Score(desired),
  createdAt: DateTime.utc(2026),
);

/// Repositories to fill before pumping, all sharing one tag store.
class InsightsWorld {
  InsightsWorld({List<Person> people = const []})
    : tags = FakeTagRepository(),
      clock = FakeClock(nowUtc: insightsNow) {
    moods = FakeMoodRepository(tags: tags);
    interactions = FakeInteractionRepository(tags: tags, moods: moods);
    this.people = FakePersonRepository(tags: tags, people: people);
  }

  final FakeTagRepository tags;
  final FakeClock clock;
  late final FakeMoodRepository moods;
  late final FakeInteractionRepository interactions;
  late final FakePersonRepository people;
  final FakePlanRepository plans = FakePlanRepository();

  Future<void> talk(
    int days,
    Set<String> who, {
    int? rating,
    int hour = 12,
    InteractionType type = InteractionType.inPerson,
    Set<String> tagIds = const {},
  }) async {
    await interactions.create(
      InteractionInput(
        moment: daysAgo(days, hour: hour),
        type: type,
        participantIds: who,
        rating: rating == null ? null : Score(rating),
        tagIds: tagIds,
      ),
    );
  }

  Future<void> mood(
    int days,
    int score, {
    int hour = 9,
    Set<String> tagIds = const {},
  }) async {
    await moods.create(
      MoodInput(
        moment: daysAgo(days, hour: hour),
        score: Score(score),
        tagIds: tagIds,
      ),
    );
  }

  /// A plan with [who], moved to [status].
  Future<void> plan(PlanStatus status, Set<String> who) async {
    final made = (await plans.create(PlanInput(title: 'Plan', personIds: who)))
        .getOrElse((f) => throw StateError('$f'));
    if (status != PlanStatus.open) await plans.setStatus(made.id, status);
  }

  /// A tag's id, made if new.
  Future<String> tag(TagKind kind, String label) async =>
      (await tags.findOrCreate(
        kind,
        label,
      )).getOrElse((f) => throw StateError('$f')).id;

  /// Opens the app on the Insights tab.
  Future<void> open(
    WidgetTester tester, {
    Size size = const Size(400, 800),
  }) async {
    await pumpOrbitApp(
      tester,
      clock: clock,
      tags: tags,
      moods: moods,
      interactions: interactions,
      people: people,
      plans: plans,
      size: size,
    );
    await openTab(tester, HomeTab.insights);
  }
}

/// Opens one of the tabs inside Insights.
Future<void> openInsightsTab(WidgetTester tester, String label) async {
  // Inside the switch: "People" is also a tab of the app itself.
  await tester.tap(
    find.descendant(
      of: find.byWidgetPredicate((widget) => widget is SlidingSegments),
      matching: find.text(label),
    ),
  );
  await tester.pumpAndSettle();
}

/// Scrolls the open tab until [finder] is on screen.
Future<void> scrollToInsight(WidgetTester tester, Finder finder) => tester
    .scrollUntilVisible(finder, 200, scrollable: find.byType(Scrollable).last);

/// Whether a sliding segment's label shows whole, not cut with "…". How
/// much it shrinks can't be judged here: the test font's square glyphs are
/// far wider than Inter's ("Overview" is 113 wide in it, about 66 in Inter).
bool segmentFits(WidgetTester tester, String text) {
  final label = find.descendant(
    // Any SlidingSegments<T>: byType matches one exact T only.
    of: find.byWidgetPredicate((widget) => widget is SlidingSegments),
    matching: find.text(text),
  );
  return !tester
      .renderObject<RenderParagraph>(
        find.descendant(of: label.first, matching: find.byType(RichText)),
      )
      .didExceedMaxLines;
}
