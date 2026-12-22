import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/tags/tag_list_holder/tag_list_holder_cubit.dart';
import 'package:orbit/presentation/tags/utils/tag_kind_labels.dart';
import 'package:orbit/presentation/tags/widgets/remove_tag_dialog.dart';
import 'package:orbit/presentation/tags/widgets/tag_label_dialog.dart';
import 'package:orbit_core/orbit_core.dart';

/// One tag in a kind's list: a handle to drag, tap to rename, and a menu
/// with Rename and Remove.
class TagRow extends StatelessWidget {
  const TagRow({required this.tag, required this.index, super.key});

  final Tag tag;

  /// Its place in the list, for the drag handle.
  final int index;

  /// Taller than a settings row (56), so a finger grabs the right handle.
  static const double _height = 64;

  Future<void> _rename(BuildContext context) async {
    final cubit = context.read<TagListHolderCubit>();
    final label = await showTagLabelDialog(
      context,
      title: 'Rename',
      hint: TagKindLabels.hint(tag.kind),
      action: 'Save',
      initial: tag.label,
    );
    if (label != null) await cubit.rename(tag, label);
  }

  Future<void> _remove(BuildContext context) async {
    final cubit = context.read<TagListHolderCubit>();
    if (await showRemoveTagDialog(context, tag)) await cubit.remove(tag);
  }

  @override
  Widget build(BuildContext context) {
    final isConnectionLabel = tag.kind == TagKind.relation;
    return ListTile(
      minTileHeight: _height,
      leading: ReorderableDragStartListener(
        index: index,
        child: const Icon(Icons.drag_indicator),
      ),
      title: Text(tag.label),
      subtitle: isConnectionLabel
          ? Text(tag.mutual ? 'Both ways' : 'One way')
          : null,
      onTap: () => unawaited(_rename(context)),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Friend goes both ways, teacher doesn't (vault: D050).
          if (isConnectionLabel)
            Switch(
              value: tag.mutual,
              onChanged: (on) => unawaited(
                context.read<TagListHolderCubit>().setMutual(tag, mutual: on),
              ),
            ),
          PopupMenuButton<VoidCallback>(
            tooltip: 'Options for ${tag.label}',
            onSelected: (action) => action(),
            itemBuilder: (_) => [
              PopupMenuItem(
                value: () => unawaited(_rename(context)),
                child: const ListTile(
                  leading: Icon(Icons.edit_outlined),
                  title: Text('Rename'),
                ),
              ),
              PopupMenuItem(
                value: () => unawaited(_remove(context)),
                child: const ListTile(
                  leading: Icon(Icons.delete_outline),
                  title: Text('Remove'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
