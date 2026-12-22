import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/insights/widgets/color_dot.dart';

/// One part of a [LegendCaption] and its colour in the bar.
typedef LegendPart = ({String text, Color color});

/// A small line under a bar, each part after a dot in the colour of what it
/// names there, so it reads as the bar's legend: "7 weeks since you met"
/// by the bar's blue, "usually ~10 days" by the grey of the usual part.
class LegendCaption extends StatelessWidget {
  const LegendCaption({required this.parts, super.key});

  final List<LegendPart> parts;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: OrbitSpacing.md,
      children: [
        for (final part in parts)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ColorDot(color: part.color),
              const SizedBox(width: OrbitSpacing.xs),
              Flexible(child: Text(part.text, style: context.text.bodySmall)),
            ],
          ),
      ],
    );
  }
}
