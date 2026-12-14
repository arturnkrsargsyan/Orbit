import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/theme/theme.dart';

/// "Any" plus one chip per option; picking the picked one again goes back
/// to "Any".
class FilterChoices<T> extends StatelessWidget {
  const FilterChoices({
    required this.labels,
    required this.selected,
    required this.onSelected,
    super.key,
  });

  final Map<T, String> labels;
  final T? selected;
  final ValueChanged<T?> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: OrbitSpacing.sm,
      runSpacing: OrbitSpacing.sm,
      children: [
        ChoiceChip(
          label: const Text('Any'),
          selected: selected == null,
          onSelected: (_) => onSelected(null),
        ),
        for (final MapEntry(key: value, value: label) in labels.entries)
          ChoiceChip(
            label: Text(label),
            selected: selected == value,
            onSelected: (_) => onSelected(selected == value ? null : value),
          ),
      ],
    );
  }
}
