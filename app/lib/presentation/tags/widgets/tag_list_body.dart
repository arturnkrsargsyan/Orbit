import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/tags/tag_list_holder/tag_list_holder_cubit.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/core/ui/layout/readable_width.dart';
import 'package:orbit/presentation/tags/widgets/tag_question.dart';
import 'package:orbit/presentation/tags/widgets/tag_row.dart';
import 'package:orbit_core/orbit_core.dart';

/// The list under a kind's app bar: loading, a note when empty, or the
/// tags to drag into order: people, filters and the forms show them that
/// way.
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
      return Padding(
        padding: EdgeInsets.zero.readable(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TagQuestion(kind),
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(OrbitSpacing.screen),
                  child: Text(
                    'None yet. Add one here, or as you fill in the forms.',
                    style: secondary,
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }
    return ReorderableListView.builder(
      // The handle starts a drag, so a tap on the row can rename and the
      // list still scrolls under a finger.
      buildDefaultDragHandles: false,
      padding: const EdgeInsets.only(bottom: OrbitSpacing.fabClearance)
          .readable(context),
      header: TagQuestion(kind),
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
