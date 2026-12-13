import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/router/app_router.gr.dart';
import 'package:orbit/presentation/interactions/interaction_form_result.dart';
import 'package:orbit_core/orbit_core.dart';

/// Opens the interaction form from a person's pages: a new interaction with
/// [personId] picked, or [interaction] to edit. A save shows up in the
/// lists by itself; a delete gets a word.
Future<void> openInteractionForm(
  BuildContext context, {
  String? personId,
  Interaction? interaction,
}) async {
  final result = await context.router.push<InteractionFormResult>(
    InteractionFormRoute(personId: personId, interaction: interaction),
  );
  if (result is InteractionDeleted && context.mounted) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Interaction deleted')));
  }
}
