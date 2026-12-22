import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/people/widgets/people_filter_button.dart';
import 'package:orbit/presentation/people/widgets/people_sort_button.dart';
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
    this.focusNode,
    super.key,
  });

  final String query;
  final PeopleSort sort;

  /// Shown as a badge on the filter button.
  final int activeFilters;
  final ValueChanged<String> onQueryChanged;
  final ValueChanged<PeopleSort> onSortChanged;
  final VoidCallback onOpenFilters;

  /// Lets the collapsed bar's search button put the cursor here.
  final FocusNode? focusNode;

  @override
  State<PeopleToolbar> createState() => _PeopleToolbarState();
}

class _PeopleToolbarState extends State<PeopleToolbar> {
  late final _controller = TextEditingController(text: widget.query);

  /// A search typed or cleared on the map shows here too.
  @override
  void didUpdateWidget(PeopleToolbar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.query != _controller.text) _controller.text = widget.query;
  }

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
            focusNode: widget.focusNode,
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
        PeopleSortButton(sort: widget.sort, onChanged: widget.onSortChanged),
        PeopleFilterButton(
          activeFilters: widget.activeFilters,
          onPressed: widget.onOpenFilters,
        ),
      ],
    );
  }
}
