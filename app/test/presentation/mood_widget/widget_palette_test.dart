import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/theme/color_contrast.dart';
import 'package:orbit/presentation/core/theme/orbit_palettes.dart';

/// The widgets keep their own copy of the colours (vault: D043, D044). This
/// works each copy out from the app's palette and fails if `MoodPalette.kt`
/// or `MoodPalette.swift` differs. To rewrite them after a palette change:
/// `UPDATE_WIDGET_PALETTE=1 flutter test test/presentation/mood_widget`.
void main() {
  const start = '  // GENERATED-PALETTE-START\n';
  const end = '  // GENERATED-PALETTE-END\n';

  String hex(Color color) =>
      '0x${color.toARGB32().toRadixString(16).toUpperCase().padLeft(8, '0')}';

  /// The palette in one language's words.
  String expected({
    required String Function(String name, Color color) one,
    required String Function(String name, List<Color> colors) list,
  }) {
    const palette = OrbitPalettes.terracotta;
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

  void checkCopy(String path, String generated) {
    final file = File(path);
    final text = file.readAsStringSync().replaceAll('\r\n', '\n');
    final from = text.indexOf(start);
    final to = text.indexOf(end);
    expect(from, isNonNegative, reason: 'The start marker is missing.');
    expect(to, greaterThan(from), reason: 'The end marker is missing.');
    final current = text.substring(from + start.length, to);
    if (Platform.environment['UPDATE_WIDGET_PALETTE'] == '1') {
      file.writeAsStringSync(
        text.replaceRange(from + start.length, to, generated),
      );
      return;
    }
    expect(current, generated);
  }

  test('the Android widget’s colours match the app’s', () {
    checkCopy(
      'android/app/src/main/kotlin/com/orbitjournal/app/widget/MoodPalette.kt',
      expected(
        one: (name, color) => '  val $name = Color(${hex(color)})\n',
        list: (name, colors) =>
            '  val $name =\n      listOf(\n'
            '${colors.map((c) => '          Color(${hex(c)}),\n').join()}'
            '      )\n',
      ),
    );
  });

  test('the iOS widget’s colours match the app’s', () {
    checkCopy(
      'ios/MoodWidget/MoodPalette.swift',
      expected(
        one: (name, color) => '  static let $name: UInt32 = ${hex(color)}\n',
        list: (name, colors) =>
            '  static let $name: [UInt32] = [\n'
            '${colors.map((c) => '    ${hex(c)},\n').join()}'
            '  ]\n',
      ),
    );
  });
}
