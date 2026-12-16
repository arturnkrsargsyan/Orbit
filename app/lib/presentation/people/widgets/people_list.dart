import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/people/people_watcher/people_watcher_cubit.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/core/ui/widgets/frosted_background.dart';
import 'package:orbit/presentation/core/ui/widgets/orbit_page_header.dart';
import 'package:orbit/presentation/core/ui/widgets/page_shortcuts.dart';
import 'package:orbit/presentation/people/widgets/active_filter_chips.dart';
import 'package:orbit/presentation/people/widgets/people_collapsed_bar.dart';
import 'package:orbit/presentation/people/widgets/people_list_message.dart';
import 'package:orbit/presentation/people/widgets/people_toolbar.dart';
import 'package:orbit/presentation/people/widgets/person_row.dart';
import 'package:orbit_core/orbit_core.dart';

/// The People tab once someone exists: a large title and search, sort and
/// filter, the active filters as chips, then the people (or why nobody
/// shows).
///
/// The title and search scroll away with the list, and a slim frosted bar
/// takes their place, so the list gets the screen (option A, 2026-12-13).
class PeopleList extends StatefulWidget {
  const PeopleList({
    super.key,
    required this.state,
    required this.onOpenFilters,
    required this.onOpenPerson,
    this.selectedId,
  });

  /// The person open beside the list, on wide screens.
  final String? selectedId;

  final PeopleWatcherState state;
  final VoidCallback onOpenFilters;
  final ValueChanged<Person> onOpenPerson;

  @override
  State<PeopleList> createState() => _PeopleListState();
}

/// Stateful for the scroll position, the search field's focus and whether
/// the bar is showing.
class _PeopleListState extends State<PeopleList> {
  final _scroll = ScrollController();
  final _searchFocus = FocusNode();
  final _headerKey = GlobalKey();
  final _collapsed = ValueNotifier(false);

  /// Height of the title and search block, measured after layout (text
  /// size changes it). Infinite until then: never collapsed.
  double _headerHeight = double.infinity;

  /// Quick enough to keep up with a scroll, slow enough not to flicker.
  static const Duration _fade = Duration(milliseconds: 180);

  /// Back to the search field: a short glide rather than a jump, so it's
  /// clear where you went.
  static const Duration _toSearch = Duration(milliseconds: 300);

  @override
  void dispose() {
    _scroll.dispose();
    _searchFocus.dispose();
    _collapsed.dispose();
    super.dispose();
  }

  /// Read after the frame: the header can only be measured once laid out.
  /// When it has scrolled far away it isn't built; the last height stands.
  void _measureHeader() {
    final height = _headerKey.currentContext?.size?.height;
    if (height == null || height == _headerHeight) return;
    _headerHeight = height;
    if (_scroll.hasClients) _updateCollapsed(_scroll.position.pixels);
  }

  /// The bar shows once the search row has passed under where it would be.
  void _updateCollapsed(double pixels) {
    _collapsed.value = pixels > _headerHeight - PeopleCollapsedBar.height;
  }

  bool _onScroll(ScrollNotification notification) {
    if (notification.depth == 0) {
      _updateCollapsed(notification.metrics.pixels);
    }
    return false;
  }

  Future<void> _goToSearch() async {
    await _scroll.animateTo(0, duration: _toSearch, curve: Curves.easeOutCubic);
    if (mounted) _searchFocus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _measureHeader();
    });
    final state = widget.state;
    final cubit = context.read<PeopleWatcherCubit>();
    final people = state.visible;
    final filter = state.filter;
    final topInset = MediaQuery.paddingOf(context).top;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      // No app bar here to set the status bar icons, so say it directly.
      value: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: PageShortcuts(
        // Ctrl+F jumps to the search field (D039).
        shortcuts: {
          const SingleActivator(LogicalKeyboardKey.keyF, control: true): () =>
              unawaited(_goToSearch()),
        },
        child: Stack(
          children: [
            NotificationListener<ScrollNotification>(
              onNotification: _onScroll,
              child: CustomScrollView(
                controller: _scroll,
                slivers: [
                  SliverToBoxAdapter(child: SizedBox(height: topInset)),
                  SliverToBoxAdapter(
                    child: Column(
                      key: _headerKey,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Laid out like the other tabs' headers, so switching
                        // tabs doesn't move the title.
                        Container(
                          height: OrbitPageHeader.compactHeight,
                          alignment: Alignment.centerLeft,
                          padding: const EdgeInsets.symmetric(
                            horizontal: OrbitSpacing.screen,
                          ),
                          child: Semantics(
                            header: true,
                            child: Text(
                              'People',
                              style: context.text.headlineMedium,
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(
                            OrbitSpacing.screen,
                            0,
                            OrbitSpacing.sm,
                            OrbitSpacing.sm,
                          ),
                          child: PeopleToolbar(
                            query: state.query,
                            sort: state.sort,
                            activeFilters: filter.activeCount,
                            focusNode: _searchFocus,
                            onQueryChanged: cubit.setQuery,
                            onSortChanged: cubit.setSort,
                            onOpenFilters: widget.onOpenFilters,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (!filter.isEmpty)
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(
                        OrbitSpacing.screen,
                        0,
                        OrbitSpacing.screen,
                        OrbitSpacing.sm,
                      ),
                      sliver: SliverToBoxAdapter(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: ActiveFilterChips(
                            filter: filter,
                            onChanged: cubit.setFilter,
                          ),
                        ),
                      ),
                    ),
                  if (people.isEmpty)
                    SliverToBoxAdapter(child: _noMatch(cubit))
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(
                        OrbitSpacing.sm,
                        0,
                        OrbitSpacing.sm,
                        OrbitSpacing.fabClearance,
                      ),
                      sliver: SliverList.builder(
                        itemCount: people.length,
                        itemBuilder: (context, index) {
                          final person = people[index];
                          return PersonRow(
                            key: ValueKey(person.id),
                            person: person,
                            lastContact: state.lastContacts[person.id],
                            lately: state.latelyFor(person.id),
                            today: state.today,
                            onTap: () => widget.onOpenPerson(person),
                            isSelected: person.id == widget.selectedId,
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
            // Rows passing under the status bar are frosted, not cut hard.
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: topInset,
              child: const FrostedBackground(),
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: ValueListenableBuilder(
                valueListenable: _collapsed,
                builder: (_, collapsed, _) => AnimatedSwitcher(
                  duration: _fade,
                  child: collapsed
                      ? PeopleCollapsedBar(
                          sort: state.sort,
                          activeFilters: filter.activeCount,
                          onSearch: _goToSearch,
                          onSortChanged: cubit.setSort,
                          onOpenFilters: widget.onOpenFilters,
                        )
                      : const SizedBox.shrink(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Nobody to show although people exist: say why and offer the way back.
  Widget _noMatch(PeopleWatcherCubit cubit) {
    final state = widget.state;
    if (state.filter.isEmpty && state.query.trim().isEmpty) {
      return PeopleListMessage(
        scrolls: false,
        icon: Icons.inventory_2_outlined,
        title: 'Everyone is archived',
        message: 'Archived people keep all their history.',
        actionLabel: 'Show archived',
        onAction: () =>
            cubit.setFilter(state.filter.copyWith(showArchived: true)),
      );
    }
    return PeopleListMessage(
      scrolls: false,
      icon: Icons.search_off,
      title: 'No one matches',
      message: state.filter.isEmpty
          ? 'Try another name.'
          : 'Try another name or fewer filters.',
      actionLabel: state.filter.isEmpty ? null : 'Clear filters',
      onAction: state.filter.isEmpty ? null : cubit.clearFilters,
    );
  }
}
