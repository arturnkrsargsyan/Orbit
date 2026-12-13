import 'package:material_ui/material_ui.dart';

/// Asks before deleting a plan. Delete is for mistakes: a plan that didn't
/// happen is worth keeping, so the dialog points there (Stage 07 answers).
Future<bool> showDeletePlanDialog(BuildContext context) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Delete this plan?'),
      content: const Text(
        'For plans made by mistake. To keep it in your history, mark it as '
        '“Didn’t happen” instead.',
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
