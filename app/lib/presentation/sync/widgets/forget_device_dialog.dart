import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';

/// Asks before unpairing [name]; true to forget.
Future<bool> showForgetDeviceDialog(
  BuildContext context, {
  required String name,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Forget $name?'),
        content: const Text(
          'They stop syncing until you pair them again. Nothing logged is '
          'deleted on either device.',
        ),
        actions: [
          TextButton(
            onPressed: () => context.router.maybePop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => context.router.maybePop(true),
            child: const Text('Forget'),
          ),
        ],
      ),
    ) ??
    false;
