import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';

/// The one-time suggestion to turn on reminders (vault: D047); true to
/// turn them on.
Future<bool> showReminderSuggestionDialog(BuildContext context) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.notifications_none),
        title: const Text('Want a gentle reminder?'),
        content: const Text(
          'Orbit can ask how you feel in the morning and evening, check in '
          'once or twice during the day, and ask again later after a low '
          'mood. Never right after you’ve logged. You can change or turn '
          'them off in Settings.',
        ),
        actions: [
          TextButton(
            onPressed: () => context.router.maybePop(false),
            child: const Text('Not now'),
          ),
          TextButton(
            onPressed: () => context.router.maybePop(true),
            child: const Text('Turn on'),
          ),
        ],
      ),
    ) ??
    false;
