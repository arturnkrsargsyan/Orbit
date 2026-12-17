import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/welcome/widgets/welcome_page.dart';
import 'package:orbit/presentation/welcome/widgets/welcome_reminder_choices.dart';

/// The welcome's page about mood reminders (vault: D047).
class WelcomeRemindersPage extends StatelessWidget {
  const WelcomeRemindersPage({required this.turn, super.key});

  final double turn;

  @override
  Widget build(BuildContext context) => WelcomePage(
    icon: Icons.notifications_none,
    turn: turn,
    title: 'A gentle reminder?',
    body:
        'Orbit can ask how you feel. Never right after you’ve logged; '
        'change or stop them any time in Settings.',
    child: const WelcomeReminderChoices(),
  );
}
