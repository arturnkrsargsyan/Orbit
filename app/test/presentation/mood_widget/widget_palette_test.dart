import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/theme/color_contrast.dart';
import 'package:orbit/presentation/core/theme/orbit_palettes.dart';

/// The Android widget keeps its own copy of the colours (vault: D043). This
/// works the copy out from the app's palette and fails if `MoodPalette.kt`
/// differs. To rewrite it after a palette change:
/// `UPDATE_WIDGET_PALETTE=1 flutter test test/presentation/mood_widget`.
void main() {
  const path =
      'android/app/src/main/kotlin/com/orbitjournal/app/widget/MoodPalette.kt';
  const start = '  // GENERATED-PALETTE-START\n';
  const end = '  // GENERATED-PALETTE-END\n';

  String hex(Color color) =>
      '0x${color.toARGB32().toRadixString(16).toUpperCase().padLeft(8, '0')}';
  String one(String name, Color color) =>
      '  val $name = Color(${hex(color)})\n';
  String list(String name, List<Color> colors) =>
      '  val $name =\n      listOf(\n'
      '${colors.map((c) => '          Color(${hex(c)}),\n').join()}'
      '      )\n';

  String expected() {
    const palette = OrbitPalettes.calmTeal;
    final light = palette.moodScaleFor(Brightness.light);
    final dark = palette.moodScaleFor(Brightness.dark);
    return [
      list('moodLight', light),
      list('moodDark', dark),
      list('textOnLight', [for (final c in light) ColorContrast.textOn(c)]),
      list('textOnDark', [for (final c in dark) ColorContrast.textOn(c)]),
      one('surfaceLight', palette.light.surface),
      one('surfaceDark', palette.dark.surface),
      one('textPrimaryLight', palette.light.textPrimary),
      one('textPrimaryDark', palette.dark.textPrimary),
      one('textSecondaryLight', palette.light.textSecondary),
      one('textSecondaryDark', palette.dark.textSecondary),
      one('accentLight', palette.light.accent),
      one('accentDark', palette.dark.accent),
    ].join();
  }

  test('the widget’s colours match the app’s', () {
    final file = File(path);
    final text = file.readAsStringSync().replaceAll('\r\n', '\n');
    final from = text.indexOf(start);
    final to = text.indexOf(end);
    expect(from, isNonNegative, reason: 'The start marker is missing.');
    expect(to, greaterThan(from), reason: 'The end marker is missing.');
    final current = text.substring(from + start.length, to);
    if (Platform.environment['UPDATE_WIDGET_PALETTE'] == '1') {
      file.writeAsStringSync(
        text.replaceRange(from + start.length, to, expected()),
      );
      return;
    }
    expect(current, expected());
  });
}
