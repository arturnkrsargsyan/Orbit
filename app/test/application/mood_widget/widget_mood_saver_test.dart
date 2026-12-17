import 'package:flutter_test/flutter_test.dart';
import 'package:orbit/application/mood_widget/mood_widget_tap.dart';
import 'package:orbit/application/mood_widget/widget_mood_saver.dart';
import 'package:orbit_core/orbit_core.dart';
import 'package:orbit_core/testing.dart';

import '../../helpers/fake_mood_widget.dart';

void main() {
  late FakeMoodRepository moods;
  late FakeMoodWidget widget;
  late WidgetMoodSaver saver;

  setUp(() {
    moods = FakeMoodRepository();
    widget = FakeMoodWidget();
    saver = WidgetMoodSaver(moods, widget);
  });

  final tappedAt = DateTime.utc(2026, 12, 16, 9);
  final tap = MoodWidgetTap(score: Score(7), at: tappedAt);

  test('logs the mood for when it was tapped, then shows it', () async {
    final result = await saver.save(tap);
    expect(result.isRight(), isTrue);
    final saved = moods.entries.single;
    expect(saved.score, Score(7));
    expect(saved.moment.utc, tappedAt);
    expect(saved.moment.offset, tappedAt.toLocal().timeZoneOffset);
    expect(widget.shown.single?.id, saved.id);
  });

  test('a failed save puts the widget back on what is stored', () async {
    moods.failNextWrite = const UnexpectedFailure('disk full');
    final result = await saver.save(tap);
    expect(result.isLeft(), isTrue);
    expect(moods.entries, isEmpty);
    // The tap's instant "Logged 7" is replaced by the truth: nothing.
    expect(widget.shown, [null]);
  });
}
