import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/core/ui/widgets/frosted_background.dart';
import 'package:orbit/presentation/people/widgets/people_filter_button.dart';
import 'package:orbit/presentation/people/widgets/people_sort_button.dart';
import 'package:orbit_core/orbit_core.dart';

/// The slim frosted bar that replaces the People title and search once they
/// have scrolled away: a small title and the same actions, with search as
/// an icon that takes you back to the field.
class PeopleCollapsedBar extends StatelessWidget {
  const PeopleCollapsedBar({
    required this.sort,
    required this.activeFilters,
    required this.onSearch,
    required this.onSortChanged,
    required this.onOpenFilters,
    super.key,
  });

  final PeopleSort sort;
  final int activeFilters;
  final VoidCallback onSearch;
  final ValueChanged<PeopleSort> onSortChanged;
  final VoidCallback onOpenFilters;

  /// A standard toolbar: the smallest that keeps 48 px tap targets.
  static const double height = kToolbarHeight;

  @override
  Widget build(BuildContext context) {
    return FrostedBackground(
      showBorder: true,
      child: Padding(
        padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top),
        child: SizedBox(
          height: height,
          child: Padding(
            padding: const EdgeInsets.only(
              left: OrbitSpacing.screen,
              right: OrbitSpacing.sm,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'People',
                    style: context.text.titleLarge,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  tooltip: 'Search people',
                  onPressed: onSearch,
                  icon: const Icon(Icons.search),
                ),
                PeopleSortButton(sort: sort, onChanged: onSortChanged),
                PeopleFilterButton(
                  activeFilters: activeFilters,
                  onPressed: onOpenFilters,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
