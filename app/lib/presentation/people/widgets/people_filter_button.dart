import 'package:material_ui/material_ui.dart';

/// Opens the People filters; a badge counts the ones in use.
class PeopleFilterButton extends StatelessWidget {
  const PeopleFilterButton({
    required this.activeFilters,
    required this.onPressed,
    super.key,
  });

  final int activeFilters;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Filter',
      onPressed: onPressed,
      icon: Badge(
        isLabelVisible: activeFilters > 0,
        label: Text('$activeFilters'),
        child: const Icon(Icons.tune),
      ),
    );
  }
}
