import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';

/// One coloured part of a [LegendCaption].
typedef LegendPart = ({String text, Color color});

/// A small line under a bar whose parts take the colours of what they
/// name in it, so it reads as the bar's legend: "7 weeks since you met"
/// in the bar's red, "usually ~10 days" in the grey of the usual part.
class LegendCaption extends StatelessWidget {
  const LegendCaption({required this.parts, super.key});

  final List<LegendPart> parts;

  static const String _separator = '  ·  ';

  @override
  Widget build(BuildContext context) {
    final base = context.text.bodySmall;
    return Text.rich(
      TextSpan(
        children: [
          for (final (i, part) in parts.indexed) ...[
            if (i > 0)
              TextSpan(
                text: _separator,
                style: TextStyle(color: context.colors.textSecondary),
              ),
            TextSpan(
              text: part.text,
              style: TextStyle(color: part.color, fontWeight: FontWeight.w600),
            ),
          ],
        ],
      ),
      style: base,
    );
  }
}
