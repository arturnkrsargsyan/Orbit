import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/welcome/welcome_setup_holder/welcome_setup_holder_cubit.dart';
import 'package:orbit/presentation/welcome/widgets/welcome_offer_buttons.dart';

/// "Turn on reminders" or "Not now". Turning on is when the phone asks to
/// allow notifications.
class WelcomeReminderActions extends StatelessWidget {
  const WelcomeReminderActions({required this.onDone, super.key});

  /// On to the next page.
  final VoidCallback onDone;

  /// Refused: on anyway, with a word on where to allow them later.
  Future<void> _turnOn(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final allowed = await context
        .read<WelcomeSetupHolderCubit>()
        .turnOnReminders();
    if (!allowed) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Notifications are off. You can allow them later in Settings.',
          ),
        ),
      );
    }
    onDone();
  }

  @override
  Widget build(BuildContext context) {
    final anyChosen = context.select(
      (WelcomeSetupHolderCubit c) => c.state.reminders.anyOn,
    );
    return WelcomeOfferButtons(
      label: 'Turn on reminders',
      // Nothing ticked: nothing to turn on.
      onYes: anyChosen ? () => unawaited(_turnOn(context)) : null,
      onNotNow: onDone,
    );
  }
}
