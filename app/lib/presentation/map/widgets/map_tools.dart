import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/map/widgets/map_labels.dart';

/// The map's buttons under the title: search, filters and Add person, and a
/// note on who stands out while a search or a filter is on.
class MapTools extends StatelessWidget {
  const MapTools({
    required this.query,
    required this.matching,
    required this.total,
    required this.activeFilters,
    required this.onSearch,
    required this.onOpenFilters,
    required this.onAddPerson,
    required this.onShowEveryone,
    super.key,
  });

  final String query;

  /// How many of [total] stand out; null when everyone does.
  final int? matching;
  final int total;
  final int activeFilters;
  final VoidCallback onSearch;
  final VoidCallback onOpenFilters;
  final VoidCallback onAddPerson;
  final VoidCallback onShowEveryone;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: OrbitSpacing.sm,
      runSpacing: OrbitSpacing.sm,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        IconButton.filledTonal(
          tooltip: 'Find someone',
          icon: const Icon(Icons.search),
          onPressed: onSearch,
        ),
        IconButton.filledTonal(
          tooltip: 'Filter',
          onPressed: onOpenFilters,
          icon: Badge(
            isLabelVisible: activeFilters > 0,
            label: Text('$activeFilters'),
            child: const Icon(Icons.tune),
          ),
        ),
        IconButton.filledTonal(
          tooltip: 'Add person',
          icon: const Icon(Icons.person_add_alt_1_outlined),
          onPressed: onAddPerson,
        ),
        if (matching case final matching?)
          InputChip(
            label: Text(
              MapLabels.standingOut(matching, total, query: query),
              overflow: TextOverflow.ellipsis,
            ),
            // Back to what's behind it: the filters, or only a search.
            onPressed: activeFilters > 0 ? onOpenFilters : onSearch,
            onDeleted: onShowEveryone,
            deleteButtonTooltipMessage: 'Show everyone',
          ),
      ],
    );
  }
}
