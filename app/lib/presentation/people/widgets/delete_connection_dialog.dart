import 'package:material_ui/material_ui.dart';

/// Asks before deleting a connection. Completes with true to delete.
Future<bool> showDeleteConnectionDialog(
  BuildContext context, {
  required String sentence,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Delete this connection?'),
      content: Text('“$sentence” will be removed from both profiles.'),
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
