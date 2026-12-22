import 'dart:io';

import 'package:flutter/services.dart';
import 'package:orbit/presentation/core/theme/orbit_typography.dart';

/// Loads the app's real typeface. Tests otherwise draw with a font of
/// square glyphs, far wider than Inter, which says nothing about whether
/// large text fits.
Future<void> loadInter() async {
  final loader = FontLoader(OrbitTypography.fontFamily);
  for (final file in Directory('assets/fonts/inter').listSync()) {
    if (file is File && file.path.endsWith('.ttf')) {
      loader.addFont(file.readAsBytes().then(ByteData.sublistView));
    }
  }
  await loader.load();
}
