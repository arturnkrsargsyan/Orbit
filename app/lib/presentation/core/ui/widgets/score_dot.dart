import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit_core/orbit_core.dart';

/// A small dot in a score's mood colour: how an interaction went, or how
/// things went lately with someone.
class ScoreDot extends StatelessWidget {
  const ScoreDot({required this.score, this.size = defaultSize, super.key});

  /// Big enough to read as a colour, small enough to stay a hint.
  static const double defaultSize = 12;

  final Score score;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: context.colors.mood(score.value),
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}
