import 'package:material_ui/material_ui.dart';

/// After "Done": offers to log how it went, so the plan and the
/// interaction stay together. Completes with true to log it now.
Future<bool> showLogPlanDialog(
  BuildContext context, {
  required String title,
}) async {
  final log = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Log it?'),
      content: Text('Write down how “$title” went while you remember.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Not now'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Log it'),
        ),
      ],
    ),
  );
  return log ?? false;
}
