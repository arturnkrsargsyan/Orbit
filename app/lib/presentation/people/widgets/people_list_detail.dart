import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/people/people_watcher/people_watcher_cubit.dart';
import 'package:orbit/presentation/core/ui/layout/breakpoints.dart';
import 'package:orbit/presentation/core/ui/layout/readable_width.dart';
import 'package:orbit/presentation/core/ui/widgets/empty_state.dart';
import 'package:orbit/presentation/people/person_screen.dart';
import 'package:orbit/presentation/people/widgets/people_list.dart';
import 'package:orbit/presentation/people/widgets/people_view_switch.dart';

/// People on a wide screen: the list on the left, the person you click on
/// the right, instead of a new page (vault: D039).
class PeopleListDetail extends StatefulWidget {
  const PeopleListDetail({
    required this.state,
    required this.onOpenFilters,
    required this.onAddPerson,
    required this.onViewChanged,
    super.key,
  });

  final PeopleWatcherState state;
  final VoidCallback onOpenFilters;
  final VoidCallback onAddPerson;
  final ValueChanged<PeopleView> onViewChanged;

  /// Whether there's room for both at [width] (of the tab's content).
  static bool fits(double width) => width >= OrbitBreakpoints.listAndDetail;

  /// As wide as a phone: the list was made for that.
  static const double listWidth = 380;

  @override
  State<PeopleListDetail> createState() => _PeopleListDetailState();
}

/// Stateful for who is open.
class _PeopleListDetailState extends State<PeopleListDetail> {
  String? _selectedId;

  @override
  Widget build(BuildContext context) {
    final selectedId = _selectedId;
    return Row(
      children: [
        SizedBox(
          width: PeopleListDetail.listWidth,
          // Its own scaffold, so Add person sits under the list and the
          // person's Log interaction under them.
          child: Scaffold(
            floatingActionButton: FloatingActionButton.extended(
              heroTag: null,
              onPressed: widget.onAddPerson,
              icon: const Icon(Icons.person_add_alt_1_outlined),
              label: const Text('Add person'),
            ),
            body: PeopleList(
              state: widget.state,
              selectedId: selectedId,
              onOpenFilters: widget.onOpenFilters,
              onViewChanged: widget.onViewChanged,
              onOpenPerson: (person) => setState(() => _selectedId = person.id),
            ),
          ),
        ),
        const VerticalDivider(width: 1),
        Expanded(
          // The page reads at its own width, not the whole tab's.
          child: ReadableWidth(
            child: selectedId == null
                ? const EmptyState(
                    icon: Icons.person_outline,
                    title: 'Pick someone',
                    message: 'Their page opens here.',
                  )
                : KeyedSubtree(
                    // A new page, with its own watchers, for each person.
                    key: ValueKey(selectedId),
                    child: Builder(
                      builder: (context) =>
                          PersonScreen(personId: selectedId)
                              .wrappedRoute(context),
                    ),
                  ),
          ),
        ),
      ],
    );
  }
}
