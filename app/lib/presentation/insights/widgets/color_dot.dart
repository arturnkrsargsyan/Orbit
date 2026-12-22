import 'package:material_ui/material_ui.dart';

/// A small dot of colour beside a number or a word, so the colour carries
/// the meaning and the text stays easy to read.
class ColorDot extends StatelessWidget {
  const ColorDot({required this.color, super.key});

  final Color color;

  static const double _size = 8;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: _size,
    child: DecoratedBox(
      decoration: BoxDecoration(shape: BoxShape.circle, color: color),
    ),
  );
}
