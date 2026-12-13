import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/interactions/utils/interaction_labels.dart';
import 'package:orbit_core/orbit_core.dart';

/// In person, call or message, as one segmented control: always exactly
/// one, so a quick log never has to think about it (in person by default).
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
    return SizedBox(
      width: double.infinity,
      child: SegmentedButton<InteractionType>(
        // The icon already says which is picked; a checkmark would push
        // the labels out on a narrow phone.
        showSelectedIcon: false,
        segments: [
          for (final type in InteractionType.values)
            ButtonSegment(
              value: type,
              icon: Icon(InteractionLabels.icon(type)),
              label: Text(InteractionLabels.type(type), softWrap: false),
            ),
        ],
        selected: {selected},
        onSelectionChanged: (types) => onChanged(types.single),
      ),
    );
  }
}
