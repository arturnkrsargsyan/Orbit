import 'package:material_ui/material_ui.dart';

/// Asks before deleting everything. Completes with true to clear.
Future<bool> showClearAllDialog(BuildContext context) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) {
      final error = Theme.of(context).colorScheme.error;
      return AlertDialog(
        title: const Text('Clear all data?'),
        content: const Text(
          'Every mood, person, interaction, connection and plan will be '
          'deleted. This can’t be undone. Your appearance settings stay.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Clear all'),
          ),
        ],
      );
    },
  );
  return confirmed ?? false;
}
