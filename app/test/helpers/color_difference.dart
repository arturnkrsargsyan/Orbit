import 'dart:math';

import 'package:material_ui/material_ui.dart';

/// How different two colours look to people (CIEDE2000): 0 is the same,
/// about 2 is just visible side by side, over 10 is clear at a glance.
/// Formula: Sharma, Wu, Dalal, "The CIEDE2000 Color-Difference Formula".
double colorDifference(Color first, Color second) {
  final (l1, a1, b1) = _lab(first);
  final (l2, a2, b2) = _lab(second);

  // Greys: a* is stretched where there is little colour.
  final meanChroma = (_length(a1, b1) + _length(a2, b2)) / 2;
  final stretch = 1 + 0.5 * (1 - _chromaShare(meanChroma));
  final c1 = _length(a1 * stretch, b1);
  final c2 = _length(a2 * stretch, b2);
  final h1 = _hue(a1 * stretch, b1);
  final h2 = _hue(a2 * stretch, b2);

  // The short way round the colour wheel.
  var hueStep = h2 - h1;
  if (hueStep > 180) hueStep -= 360;
  if (hueStep < -180) hueStep += 360;
  final deltaL = l2 - l1;
  final deltaC = c2 - c1;
  final deltaH = 2 * sqrt(c1 * c2) * sin(_radians(hueStep / 2));

  final l = (l1 + l2) / 2;
  final c = (c1 + c2) / 2;
  final h = h1 + hueStep / 2;
  final t =
      1 -
      0.17 * cos(_radians(h - 30)) +
      0.24 * cos(_radians(2 * h)) +
      0.32 * cos(_radians(3 * h + 6)) -
      0.20 * cos(_radians(4 * h - 63));
  final weightL = 1 + 0.015 * pow(l - 50, 2) / sqrt(20 + pow(l - 50, 2));
  final weightC = 1 + 0.045 * c;
  final weightH = 1 + 0.015 * c * t;
  // Blues need a turn of their own.
  final blue = exp(-pow(((h + 360) % 360 - 275) / 25, 2));
  final turn = -2 * _chromaShare(c) * sin(_radians(60 * blue));

  final partL = deltaL / weightL;
  final partC = deltaC / weightC;
  final partH = deltaH / weightH;
  return sqrt(
    partL * partL + partC * partC + partH * partH + turn * partC * partH,
  );
}

double _length(double a, double b) => sqrt(a * a + b * b);
double _radians(double degrees) => degrees * pi / 180;
double _hue(double a, double b) => (atan2(b, a) * 180 / pi + 360) % 360;

double _chromaShare(double chroma) {
  final c7 = pow(chroma, 7);
  return sqrt(c7 / (c7 + pow(25, 7)));
}

/// The colour in CIELAB (white: D65).
(double, double, double) _lab(Color color) {
  final r = _linear(color.r);
  final g = _linear(color.g);
  final b = _linear(color.b);
  final x = _curve((0.4124564 * r + 0.3575761 * g + 0.1804375 * b) / 0.95047);
  final y = _curve(0.2126729 * r + 0.7151522 * g + 0.0721750 * b);
  final z = _curve((0.0193339 * r + 0.1191920 * g + 0.9503041 * b) / 1.08883);
  return (116 * y - 16, 500 * (x - y), 200 * (y - z));
}

double _linear(double channel) => channel <= 0.04045
    ? channel / 12.92
    : pow((channel + 0.055) / 1.055, 2.4).toDouble();

double _curve(double t) =>
    t > 216 / 24389 ? pow(t, 1 / 3).toDouble() : (24389 / 27 * t + 16) / 116;
