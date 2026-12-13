import 'package:material_ui/material_ui.dart';
import 'package:orbit_core/orbit_core.dart';

/// Picks how the People list is ordered.
class PeopleSortButton extends StatelessWidget {
  const PeopleSortButton({
    required this.sort,
    required this.onChanged,
    super.key,
  });

  final PeopleSort sort;
  final ValueChanged<PeopleSort> onChanged;

  static const _labels = {
    PeopleSort.name: 'Name',
    PeopleSort.closeness: 'Closeness',
    PeopleSort.lastContact: 'Last contact',
  };

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<PeopleSort>(
      tooltip: 'Sort',
      icon: const Icon(Icons.sort),
      initialValue: sort,
      onSelected: onChanged,
      itemBuilder: (context) => [
        for (final MapEntry(key: option, value: label) in _labels.entries)
          CheckedPopupMenuItem(
            value: option,
            checked: option == sort,
            child: Text(label),
          ),
      ],
    );
  }
}
