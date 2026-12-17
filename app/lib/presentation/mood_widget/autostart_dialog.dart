import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';

/// What was answered about Autostart.
enum AutostartAnswer { open, notNow, allowed }

/// Asks to turn on Autostart, without which Xiaomi drops widget taps
/// (vault: D043). [canTell]: Orbit reads the switch itself; if not, the
/// person can say they've allowed it.
Future<AutostartAnswer> showAutostartDialog(
  BuildContext context, {
  required bool canTell,
}) async =>
    await showDialog<AutostartAnswer>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.touch_app_outlined),
        title: const Text('Let the widget log moods'),
        content: const Text(
          'This phone stops widget taps from reaching Orbit unless Orbit may '
          'Autostart. Open Autostart and switch Orbit on.',
        ),
        actions: [
          if (!canTell)
            TextButton(
              onPressed: () => context.router.maybePop(AutostartAnswer.allowed),
              child: const Text('I’ve allowed it'),
            ),
          TextButton(
            onPressed: () => context.router.maybePop(AutostartAnswer.notNow),
            child: const Text('Not now'),
          ),
          TextButton(
            onPressed: () => context.router.maybePop(AutostartAnswer.open),
            child: const Text('Open Autostart'),
          ),
        ],
      ),
    ) ??
    AutostartAnswer.notNow;
