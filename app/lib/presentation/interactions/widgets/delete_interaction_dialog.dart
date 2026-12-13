import 'package:material_ui/material_ui.dart';

/// Asks before deleting an interaction. Completes with true to delete.
///
/// When it has a mood after, says the mood stays: it was a real feeling, so
/// it keeps its place on the timeline (vault: Mood log).
Future<bool> showDeleteInteractionDialog(
  BuildContext context, {
  required bool hasMoodAfter,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Delete this interaction?'),
      content: Text(
        hasMoodAfter
            ? 'The mood you logged with it stays on your day.'
            : 'It will be removed from your day.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        TextButton(
          style: TextButton.styleFrom(
            foregroundColor: Theme.of(context).colorScheme.error,
          ),
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Delete'),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}
