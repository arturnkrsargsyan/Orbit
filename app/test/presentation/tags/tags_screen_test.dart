import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/tags/widgets/tag_row.dart';
import 'package:orbit_core/orbit_core.dart';
import 'package:orbit_core/testing.dart';

import '../../helpers/pump_orbit_app.dart';

/// Small enough steps for the list to follow the finger.
const int _dragSteps = 6;

/// Past the row above's middle, so the list swaps them.
const double _rowsUp = 1.5;
const Duration _frame = Duration(milliseconds: 16);

/// Longer than the list's drop animation.
const Duration _dropAnimation = Duration(seconds: 1);

void main() {
  Future<FakeTagRepository> openGroups(
    WidgetTester tester, {
    List<Tag> tags = const [],
    Size size = const Size(400, 800),
  }) async {
    final repository = FakeTagRepository(tags: tags);
    await pumpOrbitApp(tester, tags: repository, size: size);
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Tags'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Tags'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tags'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Groups'));
    await tester.pumpAndSettle();
    return repository;
  }

  List<String> rows(WidgetTester tester) => [
    for (final row in tester.widgetList<TagRow>(find.byType(TagRow)))
      row.tag.label,
  ];

  const lll = Tag(id: 'lll', kind: TagKind.group, label: 'LLL');
  const work = Tag(id: 'work', kind: TagKind.group, label: 'Work');

  testWidgets('Settings lists every kind with its count', (tester) async {
    final repository = FakeTagRepository(tags: const [lll, work]);
    await pumpOrbitApp(tester, tags: repository);
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Tags'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Tags'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tags'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(ListTile, 'Groups'), findsOneWidget);
    expect(find.text('2 tags'), findsOneWidget);
    expect(find.text('Roles'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Connection labels'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Connection labels'), findsOneWidget);
  });

  testWidgets('add, rename and remove a group', (tester) async {
    final repository = await openGroups(tester, tags: const [lll]);
    expect(rows(tester), ['LLL']);

    await tester.tap(find.text('Add group'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Gym');
    // The button turns on with the next frame.
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Add'));
    await tester.pumpAndSettle();
    expect(rows(tester), ['Gym', 'LLL']);

    await tester.tap(find.text('Gym'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Climbing');
    // The button turns on with the next frame.
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();
    expect(rows(tester), ['Climbing', 'LLL']);

    await tester.tap(find.byTooltip('Remove LLL'));
    await tester.pumpAndSettle();
    expect(find.text('It comes off everyone who has it.'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Remove'));
    await tester.pumpAndSettle();
    expect(rows(tester), ['Climbing']);
    expect(repository.tags.map((t) => t.label), ['Climbing']);
  });

  testWidgets('a group that exists is pointed out', (tester) async {
    await openGroups(tester, tags: const [lll]);
    await tester.tap(find.text('Add group'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'lll');
    // The button turns on with the next frame.
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Add'));
    await tester.pumpAndSettle();
    expect(find.text('There’s already a tag with that name'), findsOneWidget);
    expect(rows(tester), ['LLL']);
  });

  testWidgets('dragging a handle reorders, and the order is kept', (
    tester,
  ) async {
    final repository = await openGroups(tester, tags: const [lll, work]);
    expect(rows(tester), ['LLL', 'Work']);

    final handle = find.descendant(
      of: find.widgetWithText(TagRow, 'Work'),
      matching: find.byIcon(Icons.drag_indicator),
    );
    // The handle drags at once, no long press.
    final rowHeight = tester
        .getSize(find.widgetWithText(TagRow, 'Work'))
        .height;
    final drag = await tester.startGesture(tester.getCenter(handle));
    await tester.pump();
    // Up past the row above, in steps, as a finger moves.
    for (var step = 0; step < _dragSteps; step++) {
      await drag.moveBy(Offset(0, -rowHeight * _rowsUp / _dragSteps));
      await tester.pump(_frame);
    }
    await drag.up();
    // Frame by frame, not pumpAndSettle: the list's edge auto-scroll keeps
    // asking for frames while a row sits at the top.
    for (var elapsed = Duration.zero; elapsed < _dropAnimation;) {
      await tester.pump(_frame);
      elapsed += _frame;
    }

    expect(rows(tester), ['Work', 'LLL']);
    // Real async: closing the watch stream doesn't finish on the test's
    // fake clock.
    final saved = await tester.runAsync(
      () => repository.watchByKind(TagKind.group).first,
    );
    expect(saved!.getOrElse((_) => []).map((t) => t.label), ['Work', 'LLL']);
  });

  testWidgets('fits a narrow phone', (tester) async {
    await openGroups(
      tester,
      tags: const [lll, work],
      size: const Size(320, 640),
    );
    expect(tester.takeException(), isNull);
  });
}
