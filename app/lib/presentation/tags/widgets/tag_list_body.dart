import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/tags/tag_list_holder/tag_list_holder_cubit.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/core/ui/layout/readable_width.dart';
import 'package:orbit/presentation/tags/widgets/tag_row.dart';
import 'package:orbit_core/orbit_core.dart';

/// The list under a kind's app bar: loading, a note when empty, or the
/// tags to drag into order.
class TagListBody extends StatelessWidget {
  const TagListBody({required this.kind, super.key});

  final TagKind kind;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<TagListHolderCubit>().state;
    final secondary = context.text.bodyMedium?.copyWith(
      color: context.colors.textSecondary,
    );
    if (state.loadFailed) {
      return Center(child: Text('Couldn’t load these tags', style: secondary));
    }
    if (!state.isLoaded) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state.tags.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(OrbitSpacing.screen),
          child: Text(
            'None yet. Add one here, or as you fill in the forms.',
            style: secondary,
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    return ReorderableListView.builder(
      // The handle starts a drag, so a tap on the row can rename and the
      // list still scrolls under a finger.
      buildDefaultDragHandles: false,
      padding: const EdgeInsets.only(bottom: OrbitSpacing.fabClearance)
          .readable(context),
      header: Padding(
        padding: const EdgeInsets.fromLTRB(
          OrbitSpacing.screen,
          OrbitSpacing.sm,
          OrbitSpacing.screen,
          OrbitSpacing.md,
        ),
        child: Text(
          kind == TagKind.relation
              ? 'Drag to put them in order; tap one to rename it. Turn on '
                    'both ways for labels like friend: “Sona and Narek are '
                    'friends”, one connection for the two of them.'
              : 'Drag to put them in order: people, filters and the forms '
                    'show them this way. Tap one to rename it.',
          style: secondary,
        ),
      ),
      itemCount: state.tags.length,
      onReorderItem: context.read<TagListHolderCubit>().move,
      itemBuilder: (context, index) => TagRow(
        key: ValueKey(state.tags[index].id),
        tag: state.tags[index],
        index: index,
      ),
    );
  }
}
