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
    required this.background,
    required this.groupTones,
  });

  factory MapStyle.of(BuildContext context) {
    final colors = context.colors;
    final text = context.text;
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
      name: text.labelSmall!.copyWith(
        color: colors.textSecondary,
        // A soft edge in the background's colour, so a name stays readable
        // where it crosses a line or someone else's dot.
        shadows: [
          for (var i = 0; i < _nameHalos; i++)
            Shadow(color: colors.background, blurRadius: _nameHaloBlur),
        ],
      ),
      groupName: text.labelMedium!.copyWith(
        color: colors.textPrimary,
        fontWeight: FontWeight.w600,
      ),
      surface: colors.surface,
      background: colors.background,
      groupTones: colors.groupTones,
    );
  }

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

  /// One soft shadow is too thin to hide a line; two are enough.
  static const int _nameHalos = 2;
  static const double _nameHaloBlur = 3;

  /// Dot strength by how long since you met (vault: D037, D055). Only the
  /// circle fades; names and initials stay readable.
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

  /// What a faded dot fades into.
  final Color background;

  /// One picked per group by [toneOf].
  final List<Color> groupTones;

  /// The same colour for the same group every time. Two groups may share
  /// one; the name on each area tells them apart.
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
  ///
  /// Faded into the background but still opaque, so no line shows through
  /// under the initials.
  Color dotOf(MapPerson person) => Color.alphaBlend(
    liftColor(person.lift).withValues(alpha: opacityOf(person.recency)),
    background,
  );

  /// A dot's colour at full strength.
  Color liftColor(Lift? lift) => switch (lift) {
    Lift.lifts => lifts,
    Lift.drains => drains,
    Lift.steady || null => neutral,
  };

  /// Initials at full strength, in whichever text colour reads on the
  /// circle as faded.
  Color initialsOn(MapPerson person) => ColorContrast.textOn(dotOf(person));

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
      other.background == background &&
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
    background,
    Object.hashAll(groupTones),
  );
}
