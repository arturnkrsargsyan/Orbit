import 'package:flutter_test/flutter_test.dart';
import 'package:orbit/application/mood_widget/mood_widget_tap.dart';
import 'package:orbit_core/orbit_core.dart';

void main() {
  // 09:00 UTC on 16 December 2026.
  final at = DateTime.utc(2026, 12, 16, 9);
  Uri tap(String score) =>
      Uri.parse('orbit://mood?score=$score&at=${at.millisecondsSinceEpoch}');

  test('reads the score and when it was tapped', () {
    final parsed = MoodWidgetTap.tryParse(tap('7'));
    expect(parsed?.score, Score(7));
    expect(parsed?.at, at);
  });

  test('turns away anything else', () {
    expect(MoodWidgetTap.tryParse(null), isNull);
    expect(MoodWidgetTap.tryParse(tap('0')), isNull);
    expect(MoodWidgetTap.tryParse(tap('11')), isNull);
    expect(MoodWidgetTap.tryParse(tap('seven')), isNull);
    expect(MoodWidgetTap.tryParse(Uri.parse('orbit://mood?score=7')), isNull);
    expect(
      MoodWidgetTap.tryParse(Uri.parse('https://mood?score=7&at=1')),
      isNull,
    );
  });
}
