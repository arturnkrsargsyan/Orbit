import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/theme/theme.dart';

import '../../../helpers/color_difference.dart';

/// How far apart two colours must be to be told apart at a glance, in a dot
/// as small as the timeline's (CIEDE2000; about 2 is just visible side by
/// side). The scale before Sunrise went down to 4.8 (vault: D053).
const double _easyToTellApart = 9;

void main() {
  const palette = OrbitPalettes.terracotta;

  group('Terracotta', () {
    test('has exactly 10 mood colours in each brightness', () {
      expect(palette.moodScale, hasLength(10));
      expect(palette.moodScaleDark, hasLength(10));
    });

    for (final brightness in Brightness.values) {
      group(brightness.name, () {
        final theme = OrbitTheme.build(palette, brightness);
        final colors = theme.extension<OrbitColors>()!;

        test('builds a theme with Orbit colours', () {
          expect(theme.brightness, brightness);
          expect(colors.moodScale, hasLength(10));
        });

        test('text on every mood colour is readable (WCAG AA, 4.5:1)', () {
          for (var score = 1; score <= 10; score++) {
            expect(
              ColorContrast.ratio(colors.onMood(score), colors.mood(score)),
              greaterThanOrEqualTo(4.5),
              reason: 'score $score',
            );
          }
        });

        test('neighbouring moods are easy to tell apart', () {
          for (var score = 1; score < 10; score++) {
            expect(
              colorDifference(colors.mood(score), colors.mood(score + 1)),
              greaterThanOrEqualTo(_easyToTellApart),
              reason: '$score and ${score + 1}',
            );
          }
        });

        test('the accent never looks like a mood', () {
          for (var score = 1; score <= 10; score++) {
            expect(
              colorDifference(colors.accent, colors.mood(score)),
              greaterThanOrEqualTo(_easyToTellApart),
              reason: 'score $score',
            );
          }
        });

        test('group colours look like no mood, accent or each other', () {
          for (final (i, tone) in colors.groupTones.indexed) {
            final others = {
              for (var score = 1; score <= 10; score++)
                'mood $score': colors.mood(score),
              'accent': colors.accent,
              for (final (j, other) in colors.groupTones.indexed)
                if (j != i) 'group $j': other,
            };
            for (final MapEntry(key: name, value: other) in others.entries) {
              expect(
                colorDifference(tone, other),
                greaterThanOrEqualTo(_easyToTellApart),
                reason: 'group $i and $name',
              );
            }
          }
        });

        test('body text is readable on background and surface', () {
          final scheme = palette.scheme(brightness);
          expect(
            ColorContrast.ratio(scheme.textPrimary, scheme.background),
            greaterThanOrEqualTo(7),
          );
          expect(
            ColorContrast.ratio(scheme.textSecondary, scheme.surface),
            greaterThanOrEqualTo(4.5),
          );
          expect(
            ColorContrast.ratio(scheme.onAccent, scheme.accent),
            greaterThanOrEqualTo(4.5),
          );
        });
      });
    }
  });

  test('mood() rejects scores outside 1–10', () {
    final colors = OrbitColors.from(OrbitPalettes.terracotta, Brightness.light);

    expect(() => colors.mood(0), throwsRangeError);
    expect(() => colors.mood(11), throwsRangeError);
  });

  test('the theme uses the bundled Inter font', () {
    final theme = OrbitTheme.light();

    expect(theme.textTheme.bodyLarge?.fontFamily, 'Inter');
    expect(theme.textTheme.headlineMedium?.fontFamily, 'Inter');
  });
}
