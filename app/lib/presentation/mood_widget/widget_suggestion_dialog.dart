import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';

/// The one-time suggestion to add the widget (vault: D043); true to add.
/// [needsAutostart]: a Xiaomi phone, so it says one more step follows.
Future<bool> showWidgetSuggestionDialog(
  BuildContext context, {
  required bool needsAutostart,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.widgets_outlined),
        title: const Text('Log your mood from the home screen'),
        content: Text(
          'Add Orbit’s widget and a mood is one tap away, without opening '
          'the app.'
          '${needsAutostart ? ' On this phone it also needs Autostart, '
                    'which Orbit will help you turn on next.' : ''}',
        ),
        actions: [
          TextButton(
            onPressed: () => context.router.maybePop(false),
            child: const Text('Not now'),
          ),
          TextButton(
            onPressed: () => context.router.maybePop(true),
            child: const Text('Add widget'),
          ),
        ],
      ),
    ) ??
    false;
