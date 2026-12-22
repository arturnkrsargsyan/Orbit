import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/home_shell/widgets/curved_nav_bar.dart';
import 'package:orbit/presentation/home_shell/widgets/home_tab.dart';
import 'package:orbit/presentation/people/widgets/people_view_switch.dart';

/// [tab]'s item in the phone's bar. Not find.byTooltip: that one looks for
/// the tooltip screen readers get, and here they get the item's label.
Finder navItem(HomeTab tab) => find.descendant(
  of: find.byType(CurvedNavBar),
  matching: find.byWidgetPredicate(
    (widget) => widget is Tooltip && widget.message == tab.label,
  ),
);

/// [tab] in the phone's bar, which shows icons only, or in the side rail.
Finder homeTab(HomeTab tab) {
  final inBar = navItem(tab);
  return inBar.evaluate().isNotEmpty
      ? inBar
      : find.descendant(
          of: find.byType(NavigationRail),
          matching: find.text(tab.label),
        );
}

Future<void> openTab(WidgetTester tester, HomeTab tab) async {
  await tester.tap(homeTab(tab));
  await tester.pumpAndSettle();
}

/// Switches People to [view]; it opens on the map.
Future<void> showPeopleAs(WidgetTester tester, PeopleView view) async {
  await tester.tap(
    find.descendant(
      of: find.byType(PeopleViewSwitch),
      matching: find.text(view.label),
    ),
  );
  await tester.pumpAndSettle();
}

/// The People tab as a list; with nobody added yet, its empty page.
Future<void> openPeopleList(WidgetTester tester) async {
  await openTab(tester, HomeTab.people);
  if (find.byType(PeopleViewSwitch).evaluate().isNotEmpty) {
    await showPeopleAs(tester, PeopleView.list);
  }
}
