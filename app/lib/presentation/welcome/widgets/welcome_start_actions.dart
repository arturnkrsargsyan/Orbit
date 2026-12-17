import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/router/app_router.gr.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/moods/mood_sheet.dart';

/// The welcome's last buttons: a first step, or just look around.
class WelcomeStartActions extends StatelessWidget {
  const WelcomeStartActions({super.key});

  /// Back to Today with the mood sheet open.
  Future<void> _logMood(BuildContext context) async {
    final router = context.router;
    await router.maybePop();
    final navigator = router.navigatorKey.currentContext;
    if (navigator != null && navigator.mounted) {
      unawaited(showMoodSheet(navigator));
    }
  }

  /// To People, with the form for someone new on top.
  void _addSomeone(BuildContext context) => unawaited(
    context.router.replaceAll([
      const HomeShellRoute(children: [PeopleRoute()]),
      PersonFormRoute(),
    ]),
  );

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      FilledButton(
        onPressed: () => unawaited(_logMood(context)),
        child: const Text('Log your first mood'),
      ),
      const SizedBox(height: OrbitSpacing.sm),
      OutlinedButton(
        onPressed: () => _addSomeone(context),
        child: const Text('Add someone'),
      ),
      TextButton(
        onPressed: () => unawaited(context.router.maybePop()),
        child: const Text('Just look around'),
      ),
    ],
  );
}
