import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/theme/color_contrast.dart';
import 'package:orbit/presentation/core/theme/orbit_palette.dart';

/// Orbit's own colours, available anywhere through `context.colors`.
///
/// Material's `ColorScheme` covers buttons and bars; this extension adds the
/// mood scale and the named colours screens use directly.
@immutable
class OrbitColors extends ThemeExtension<OrbitColors> {
  const OrbitColors({
    required this.background,
    required this.surface,
    required this.surfaceMuted,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.accent,
    required this.onAccent,
    required this.accentSoft,
    required this.moodScale,
    required this.avatarTones,
    required this.groupTones,
  });

  factory OrbitColors.from(OrbitPalette palette, Brightness brightness) {
    final scheme = palette.scheme(brightness);
    return OrbitColors(
      background: scheme.background,
      surface: scheme.surface,
      surfaceMuted: scheme.surfaceMuted,
      border: scheme.border,
      textPrimary: scheme.textPrimary,
      textSecondary: scheme.textSecondary,
      accent: scheme.accent,
      onAccent: scheme.onAccent,
      accentSoft: scheme.accentSoft,
      moodScale: palette.moodScaleFor(brightness),
      avatarTones: _avatarTonesFor(brightness),
      groupTones: palette.groupTonesFor(brightness),
    );
  }

  /// Hues spread round the colour wheel, so neighbours in a list rarely
  /// share a tone.
  static const List<double> _avatarHues = [12, 38, 95, 160, 195, 225, 265, 320];

  /// Soft, low-saturation tones: pale on light, deep on dark. Kept apart
  /// from the mood scale, so an avatar's colour never reads as a score.
  static List<Color> _avatarTonesFor(Brightness brightness) {
    final isLight = brightness == Brightness.light;
    return [
      for (final hue in _avatarHues)
        HSLColor.fromAHSL(
          1,
          hue,
          isLight ? 0.45 : 0.30,
          isLight ? 0.85 : 0.32,
        ).toColor(),
    ];
  }

  final Color background;
  final Color surface;
  final Color surfaceMuted;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;
  final Color accent;
  final Color onAccent;
  final Color accentSoft;

  /// Index 0 is score 1. Prefer [mood] over indexing this directly.
  final List<Color> moodScale;

  /// Background tones for people's initials; see [avatarTone].
  final List<Color> avatarTones;

  /// Colours for people's groups on the map.
  final List<Color> groupTones;

  /// The same tone for the same [name] every time.
  Color avatarTone(String name) {
    // A simple hash of our own: String.hashCode may change between Dart
    // versions, and a person's colour shouldn't.
    var hash = 0;
    for (final unit in name.trim().toLowerCase().codeUnits) {
      hash = (hash * 31 + unit) & 0x7fffffff;
    }
    return avatarTones[hash % avatarTones.length];
  }

  /// The colour of a 1–10 [score] (mood, interaction rating or closeness).
  Color mood(int score) {
    RangeError.checkValueInInterval(score, 1, 10, 'score');
    return moodScale[score - 1];
  }

  /// Readable text colour on top of [mood] for [score].
  Color onMood(int score) => ColorContrast.textOn(mood(score));

  @override
  OrbitColors copyWith({
    Color? background,
    Color? surface,
    Color? surfaceMuted,
    Color? border,
    Color? textPrimary,
    Color? textSecondary,
    Color? accent,
    Color? onAccent,
    Color? accentSoft,
    List<Color>? moodScale,
    List<Color>? avatarTones,
    List<Color>? groupTones,
  }) => OrbitColors(
    background: background ?? this.background,
    surface: surface ?? this.surface,
    surfaceMuted: surfaceMuted ?? this.surfaceMuted,
    border: border ?? this.border,
    textPrimary: textPrimary ?? this.textPrimary,
    textSecondary: textSecondary ?? this.textSecondary,
    accent: accent ?? this.accent,
    onAccent: onAccent ?? this.onAccent,
    accentSoft: accentSoft ?? this.accentSoft,
    moodScale: moodScale ?? this.moodScale,
    avatarTones: avatarTones ?? this.avatarTones,
    groupTones: groupTones ?? this.groupTones,
  );

  @override
  OrbitColors lerp(OrbitColors? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return OrbitColors(
      background: mix(background, other.background),
      surface: mix(surface, other.surface),
      surfaceMuted: mix(surfaceMuted, other.surfaceMuted),
      border: mix(border, other.border),
      textPrimary: mix(textPrimary, other.textPrimary),
      textSecondary: mix(textSecondary, other.textSecondary),
      accent: mix(accent, other.accent),
      onAccent: mix(onAccent, other.onAccent),
      accentSoft: mix(accentSoft, other.accentSoft),
      moodScale: [
        for (var i = 0; i < moodScale.length; i++)
          mix(moodScale[i], other.moodScale[i]),
      ],
      avatarTones: [
        for (var i = 0; i < avatarTones.length; i++)
          mix(avatarTones[i], other.avatarTones[i]),
      ],
      groupTones: [
        for (var i = 0; i < groupTones.length; i++)
          mix(groupTones[i], other.groupTones[i]),
      ],
    );
  }
}
