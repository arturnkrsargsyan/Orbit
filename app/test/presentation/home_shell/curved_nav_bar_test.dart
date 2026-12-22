import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/home_shell/widgets/curved_nav_bar.dart';
import 'package:orbit/presentation/home_shell/widgets/home_tab.dart';
import 'package:orbit/presentation/home_shell/widgets/nav_curve.dart';

import '../../helpers/home_tabs.dart';

void main() {
  const phone = Size(320, 640);

  /// The gesture area at the bottom of the screen.
  const gestures = 24.0;

  Future<void> pumpBar(
    WidgetTester tester,
    HomeTab open, {
    bool removeAnimations = false,
    ValueChanged<HomeTab>? onOpen,
  }) async {
    tester.view
      ..physicalSize = phone
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: OrbitTheme.dark(),
        home: MediaQuery(
          data: MediaQueryData(
            size: phone,
            viewPadding: const EdgeInsets.only(bottom: gestures),
            disableAnimations: removeAnimations,
          ),
          child: Scaffold(
            bottomNavigationBar: CurvedNavBar(
              open: open,
              onOpen: onOpen ?? (_) {},
            ),
          ),
        ),
      ),
    );
  }

  double planetAt(WidgetTester tester) {
    final paint = tester.widget<CustomPaint>(
      find.byWidgetPredicate(
        (w) => w is CustomPaint && w.painter is NavCurvePainter,
      ),
    );
    return (paint.painter! as NavCurvePainter).planetAt;
  }

  test('the arc: 58 in the middle, 48 at the edges', () {
    expect(NavCurve.sideHeight + NavCurve.riseAt(0.5), 58);
    expect(NavCurve.sideHeight + NavCurve.riseAt(0), 48);
    expect(NavCurve.riseAt(0.2), closeTo(NavCurve.riseAt(0.8), 0.001));
  });

  testWidgets('every tab is a full tap target above the gesture area', (
    tester,
  ) async {
    final opened = <HomeTab>[];
    await pumpBar(tester, HomeTab.today, onOpen: opened.add);
    for (final tab in HomeTab.values) {
      final target = tester.getRect(
        find.descendant(of: navItem(tab), matching: find.byType(InkResponse)),
      );
      expect(target.height, greaterThanOrEqualTo(48));
      expect(target.width, greaterThanOrEqualTo(48));
      expect(target.bottom, lessThanOrEqualTo(phone.height - gestures));
      await tester.tap(navItem(tab));
    }
    expect(opened, HomeTab.values);
  });

  testWidgets('screen readers hear the names and which one is open', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpBar(tester, HomeTab.people);
    expect(
      tester.getSemantics(find.bySemanticsLabel('People')),
      isSemantics(isButton: true, isSelected: true, hasTapAction: true),
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel('Today')),
      isSemantics(isButton: true, isSelected: false, hasTapAction: true),
    );
    handle.dispose();
  });

  testWidgets('the planet slides to the open tab', (tester) async {
    await pumpBar(tester, HomeTab.today);
    final from = planetAt(tester);
    await pumpBar(tester, HomeTab.insights);
    await tester.pump(CurvedNavBar.slide ~/ 2);
    expect(planetAt(tester), greaterThan(from));
    expect(planetAt(tester), lessThan(5 / 6));
    await tester.pumpAndSettle();
    expect(planetAt(tester), closeTo(5 / 6, 0.001));
  });

  testWidgets('with animations removed it is simply there', (tester) async {
    await pumpBar(tester, HomeTab.today, removeAnimations: true);
    await pumpBar(tester, HomeTab.insights, removeAnimations: true);
    await tester.pump();
    expect(planetAt(tester), closeTo(5 / 6, 0.001));
  });
}
