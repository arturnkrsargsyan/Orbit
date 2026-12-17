import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/theme/theme.dart';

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
