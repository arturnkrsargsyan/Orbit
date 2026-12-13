import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/ui/widgets/sliding_segments.dart';
import 'package:orbit/presentation/interactions/utils/interaction_labels.dart';
import 'package:orbit_core/orbit_core.dart';

/// In person, call or message: always exactly one, so a quick log never has
/// to think about it (in person by default).
class InteractionTypePicker extends StatelessWidget {
  const InteractionTypePicker({
    required this.selected,
    required this.onChanged,
    super.key,
  });

  final InteractionType selected;
  final ValueChanged<InteractionType> onChanged;

  @override
  Widget build(BuildContext context) {
    return SlidingSegments<InteractionType>(
      segments: [
        for (final type in InteractionType.values)
          SlidingSegment(
            value: type,
            icon: InteractionLabels.icon(type),
            label: InteractionLabels.type(type),
          ),
      ],
      selected: selected,
      onChanged: onChanged,
    );
  }
}
