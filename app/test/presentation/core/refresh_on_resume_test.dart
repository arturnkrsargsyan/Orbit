import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit_core/testing.dart';

import '../../helpers/fake_mood_widget.dart';
import '../../helpers/pump_orbit_app.dart';

void main() {
  Future<void> comeBack(WidgetTester tester) async {
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pumpAndSettle();
  }

  testWidgets('coming back reads the data again, for the widget’s moods', (
    tester,
  ) async {
    final refresher = FakeDataRefresher();
    await pumpOrbitApp(tester, dataRefresher: refresher);
    expect(refresher.refreshes, 0);
    await comeBack(tester);
    expect(refresher.refreshes, 1);
  });

  testWidgets('without the widget, nothing to read again', (tester) async {
    final refresher = FakeDataRefresher();
    await pumpOrbitApp(
      tester,
      dataRefresher: refresher,
      moodWidget: FakeMoodWidget(isSupported: false),
    );
    await comeBack(tester);
    expect(refresher.refreshes, 0);
  });
}
