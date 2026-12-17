import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/insights/utils/insight_colors.dart';
import 'package:orbit_core/orbit_core.dart';

/// The map's colours and text, taken from the app theme as it is (vault:
/// D037: no theming work of its own).
@immutable
class MapStyle {
  const MapStyle({
    required this.lifts,
    required this.drains,
    required this.neutral,
    required this.you,
    required this.onYou,
    required this.line,
    required this.orbit,
    required this.star,
    required this.initials,
    required this.name,
    required this.groupName,
    required this.surface,
    required this.groupTones,
  });

  factory MapStyle.of(BuildContext context) {
    final colors = context.colors;
    final text = context.text;
    final isLight = Theme.of(context).brightness == Brightness.light;
    return MapStyle(
      lifts: InsightColors.good(colors),
      drains: InsightColors.bad(colors),
      neutral: Color.lerp(
        colors.textSecondary,
        colors.background,
        _neutralFade,
      )!,
      you: colors.accent,
      onYou: colors.onAccent,
      line: colors.textSecondary.withValues(alpha: _lineOpacity),
      orbit: colors.border,
      star: colors.textSecondary,
      initials: text.labelLarge!.copyWith(fontWeight: FontWeight.w600),
      name: text.labelSmall!.copyWith(color: colors.textSecondary),
      groupName: text.labelMedium!.copyWith(
        color: colors.textPrimary,
        fontWeight: FontWeight.w600,
      ),
      surface: colors.surface,
      groupTones: [
        for (final hue in _groupHues)
          HSLColor.fromAHSL(
            1,
            hue,
            _groupSaturation,
            isLight ? _groupLightnessLight : _groupLightnessDark,
          ).toColor(),
      ],
    );
  }

  /// Group hues are greens, teals, violets and pinks: clear of the mood
  /// scale's blues and oranges and of the clay accent, so an area never
  /// reads as lift, drain or you.
  static const List<double> _groupHues = [80, 115, 150, 175, 270, 295, 320];

  /// Strong enough that a faint wash of it still shows; lighter on dark
  /// so it doesn't sink into the background.
  static const double _groupSaturation = 0.55;
  static const double _groupLightnessLight = 0.5;
  static const double _groupLightnessDark = 0.65;

  /// A group's area is a faint wash with a clearer edge: the edge does
  /// the separating, the wash only says "inside".
  static const double _areaFillOpacity = 0.08;
  static const double _areaEdgeOpacity = 0.4;

  /// How much of the group's colour tints its name pill: enough to tie
  /// the name to its area, little enough for the name to read.
  static const double _pillTint = 0.2;

  /// Grey for "not enough data yet" and "steady": the text grey pulled
  /// toward the background, so it reads as quiet next to lift and drain.
  static const double _neutralFade = 0.45;

  /// Lines stay behind the dots: visible, never louder than a dot.
  static const double _lineOpacity = 0.4;

  /// Dot strength by how long since you met (vault: D037, on trial).
  static const double _recentOpacity = 1;
  static const double _fadingOpacity = 0.6;
  static const double _fadedOpacity = 0.35;

  final Color lifts;
  final Color drains;
  final Color neutral;
  final Color you;
  final Color onYou;
  final Color line;
  final Color orbit;
  final Color star;

  /// Its size is set per dot; the colour per lift.
  final TextStyle initials;
  final TextStyle name;
  final TextStyle groupName;

  /// Behind a group's name, under its colour.
  final Color surface;

  /// One picked per group by [toneOf].
  final List<Color> groupTones;

  /// The same colour for the same group every time. Neighbours may
  /// share one; the space between groups still tells them apart.
  Color toneOf(String groupId) {
    // A hash of our own: String.hashCode may change between Dart
    // versions, and a group's colour shouldn't.
    var hash = 0;
    for (final unit in groupId.codeUnits) {
      hash = (hash * 31 + unit) & 0x7fffffff;
    }
    return groupTones[hash % groupTones.length];
  }

  Color areaFill(Color tone) => tone.withValues(alpha: _areaFillOpacity);
  Color areaEdge(Color tone) => tone.withValues(alpha: _areaEdgeOpacity);
  Color pillOf(Color tone) =>
      Color.alphaBlend(tone.withValues(alpha: _pillTint), surface);

  /// The dot's colour: does time with them usually lift you, drain you, or
  /// neither (or is there too little to tell).
  Color dotOf(MapPerson person) {
    final base = switch (person.lift) {
      Lift.lifts => lifts,
      Lift.drains => drains,
      Lift.steady || null => neutral,
    };
    return base.withValues(alpha: opacityOf(person.recency));
  }

  /// Initials that read on [dotOf], faded the same.
  Color initialsOn(MapPerson person) =>
      ColorContrast.textOn(dotOf(person).withValues(alpha: 1))
          .withValues(alpha: opacityOf(person.recency));

  static double opacityOf(MapRecency recency) => switch (recency) {
    MapRecency.recent => _recentOpacity,
    MapRecency.fading => _fadingOpacity,
    MapRecency.faded => _fadedOpacity,
  };

  @override
  bool operator ==(Object other) =>
      other is MapStyle &&
      other.lifts == lifts &&
      other.drains == drains &&
      other.neutral == neutral &&
      other.you == you &&
      other.onYou == onYou &&
      other.line == line &&
      other.orbit == orbit &&
      other.star == star &&
      other.initials == initials &&
      other.name == name &&
      other.groupName == groupName &&
      other.surface == surface &&
      listEquals(other.groupTones, groupTones);

  @override
  int get hashCode => Object.hash(
    lifts,
    drains,
    neutral,
    you,
    onYou,
    line,
    orbit,
    star,
    initials,
    name,
    groupName,
    surface,
    Object.hashAll(groupTones),
  );
}
