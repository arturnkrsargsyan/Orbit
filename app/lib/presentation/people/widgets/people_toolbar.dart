import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit_core/orbit_core.dart';

/// Search, sort and filter above the People list.
class PeopleToolbar extends StatefulWidget {
  const PeopleToolbar({
    required this.query,
    required this.sort,
    required this.activeFilters,
    required this.onQueryChanged,
    required this.onSortChanged,
    required this.onOpenFilters,
    super.key,
  });

  final String query;
  final PeopleSort sort;

  /// Shown as a badge on the filter button.
  final int activeFilters;
  final ValueChanged<String> onQueryChanged;
  final ValueChanged<PeopleSort> onSortChanged;
  final VoidCallback onOpenFilters;

  static const _sortLabels = {
    PeopleSort.name: 'Name',
    PeopleSort.closeness: 'Closeness',
    PeopleSort.lastContact: 'Last contact',
  };

  @override
  State<PeopleToolbar> createState() => _PeopleToolbarState();
}

class _PeopleToolbarState extends State<PeopleToolbar> {
  late final _controller = TextEditingController(text: widget.query);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _clear() {
    _controller.clear();
    widget.onQueryChanged('');
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _controller,
            onChanged: widget.onQueryChanged,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              isDense: true,
              hintText: 'Search people',
              prefixIcon: const Icon(Icons.search),
              // Rebuilt with the parent on every keystroke, so the clear
              // button appears as soon as there is text.
              suffixIcon: widget.query.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Clear search',
                      icon: const Icon(Icons.close),
                      onPressed: _clear,
                    ),
            ),
          ),
        ),
        const SizedBox(width: OrbitSpacing.xs),
        PopupMenuButton<PeopleSort>(
          tooltip: 'Sort',
          icon: const Icon(Icons.sort),
          initialValue: widget.sort,
          onSelected: widget.onSortChanged,
          itemBuilder: (context) => [
            for (final MapEntry(key: sort, value: label)
                in PeopleToolbar._sortLabels.entries)
              CheckedPopupMenuItem(
                value: sort,
                checked: sort == widget.sort,
                child: Text(label),
              ),
          ],
        ),
        IconButton(
          tooltip: 'Filter',
          onPressed: widget.onOpenFilters,
          icon: Badge(
            isLabelVisible: widget.activeFilters > 0,
            label: Text('${widget.activeFilters}'),
            child: const Icon(Icons.tune),
          ),
        ),
      ],
    );
  }
}
