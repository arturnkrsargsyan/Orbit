import 'package:flutter_test/flutter_test.dart';
import 'package:orbit/application/mood_widget/mood_widget_mirror.dart';
import 'package:orbit_core/orbit_core.dart';
import 'package:orbit_core/testing.dart';

import '../../helpers/fake_mood_widget.dart';

void main() {
  MoodInput mood(int score, int hour) => MoodInput(
    moment: LocalMoment.fromLocal(
      DateTime(2026, 12, 16, hour),
      const Duration(hours: 4),
    ),
    score: Score(score),
  );

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  test('follows the newest mood as it changes', () async {
    final moods = FakeMoodRepository();
    final widget = FakeMoodWidget();
    final mirror = MoodWidgetMirror(moods, widget)..start();
    await settle();
    expect(widget.shown, [null]);

    final created = (await moods.create(mood(7, 9)))
        .getOrElse((_) => throw StateError('not saved'));
    await settle();
    expect(widget.shown.last?.score, Score(7));

    await moods.delete(created.id);
    await settle();
    expect(widget.shown.last, isNull);
    await mirror.dispose();
  });

  test('without the widget, it does nothing', () async {
    final widget = FakeMoodWidget(isSupported: false);
    final mirror = MoodWidgetMirror(FakeMoodRepository(), widget)..start();
    await settle();
    expect(widget.shown, isEmpty);
    await mirror.dispose();
  });
}
