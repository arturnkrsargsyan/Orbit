import 'package:flutter_test/flutter_test.dart';
import 'package:orbit/application/mood_widget/widget_nudges.dart';
import 'package:orbit/application/mood_widget/widget_setup.dart';
import 'package:orbit_core/testing.dart';

import '../../helpers/fake_mood_widget.dart';
import '../../helpers/fake_widget_setup.dart';

void main() {
  late FakeClock clock;
  late FakeSettingsRepository settings;
  late FakeWidgetSetup setup;

  setUp(() {
    clock = FakeClock(nowUtc: DateTime.utc(2026, 12, 17, 9));
    settings = FakeSettingsRepository();
    setup = FakeWidgetSetup();
  });

  WidgetNudges nudges({bool supported = true}) => WidgetNudges(
    settings,
    FakeMoodWidget(isSupported: supported),
    setup,
    clock,
  );

  group('the suggestion', () {
    test('comes once three moods are logged', () async {
      expect(await nudges().next(moodCount: 2), isNull);
      expect(await nudges().next(moodCount: 3), WidgetNudge.suggestWidget);
    });

    test('is said once', () async {
      await nudges().markSuggested();
      expect(await nudges().next(moodCount: 3), isNull);
    });

    test('isn’t needed when the widget is placed', () async {
      setup.onHomeScreen = true;
      expect(await nudges().next(moodCount: 3), isNull);
    });

    test('never comes where there is no widget', () async {
      expect(await nudges(supported: false).next(moodCount: 3), isNull);
    });
  });

  group('the Autostart reminder', () {
    setUp(() => setup.onHomeScreen = true);

    test('comes when Xiaomi would block the placed widget', () async {
      setup.autostartState = AutostartState.blocked;
      expect(await nudges().next(moodCount: 3), WidgetNudge.allowAutostart);
      setup.autostartState = AutostartState.allowed;
      expect(await nudges().next(moodCount: 3), isNull);
    });

    test('Not now keeps it quiet for a week', () async {
      setup.autostartState = AutostartState.blocked;
      await nudges().quietAutostart();
      clock.advance(const Duration(days: 6));
      expect(await nudges().next(moodCount: 3), isNull);
      clock.advance(const Duration(days: 1));
      expect(await nudges().next(moodCount: 3), WidgetNudge.allowAutostart);
    });

    test('where the switch can’t be read, “I’ve allowed it” ends it', () async {
      setup.autostartState = AutostartState.unknown;
      expect(await nudges().next(moodCount: 3), WidgetNudge.allowAutostart);
      await nudges().confirmAutostart();
      expect(await nudges().next(moodCount: 3), isNull);
    });

    test('not on other phones', () async {
      expect(await nudges().next(moodCount: 3), isNull);
    });
  });
}
