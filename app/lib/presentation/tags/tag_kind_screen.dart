import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/tags/tag_list_holder/tag_list_holder_cubit.dart';
import 'package:orbit/di/locator.dart';
import 'package:orbit/presentation/tags/utils/tag_kind_labels.dart';
import 'package:orbit/presentation/tags/widgets/tag_label_dialog.dart';
import 'package:orbit/presentation/tags/widgets/tag_list_body.dart';
import 'package:orbit_core/orbit_core.dart';

/// One kind's tags (vault: D049): drag to order, tap to rename, remove,
/// add. The order shows on people, in filters and in the forms' choices.
@RoutePage()
class TagKindScreen extends StatelessWidget implements AutoRouteWrapper {
  const TagKindScreen({required this.kind, super.key});

  final TagKind kind;

  @override
  Widget wrappedRoute(BuildContext context) => BlocProvider(
    create: (_) => Locator.tagListHolderCubit..start(kind),
    child: this,
  );

  Future<void> _add(BuildContext context) async {
    final cubit = context.read<TagListHolderCubit>();
    final label = await showTagLabelDialog(
      context,
      title: TagKindLabels.add(kind),
      hint: TagKindLabels.hint(kind),
      action: 'Add',
    );
    if (label != null) await cubit.add(label);
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<TagListHolderCubit, TagListHolderState>(
      listenWhen: (previous, current) => current.problem != null,
      listener: (context, state) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(content: Text(TagKindLabels.problem(state.problem!))),
          );
        context.read<TagListHolderCubit>().problemShown();
      },
      child: Scaffold(
        appBar: AppBar(title: Text(TagKindLabels.title(kind))),
        body: TagListBody(kind: kind),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => unawaited(_add(context)),
          icon: const Icon(Icons.add),
          label: Text(TagKindLabels.add(kind)),
        ),
      ),
    );
  }
}
