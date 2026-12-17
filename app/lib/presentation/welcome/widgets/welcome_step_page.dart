import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/welcome/welcome_step.dart';
import 'package:orbit/presentation/welcome/widgets/welcome_page.dart';
import 'package:orbit/presentation/welcome/widgets/welcome_reminders_page.dart';
import 'package:orbit/presentation/welcome/widgets/welcome_widget_page.dart';

/// The page for one [step] of the welcome.
class WelcomeStepPage extends StatelessWidget {
  const WelcomeStepPage({required this.step, required this.turn, super.key});

  final WelcomeStep step;

  /// How far the people in the art are turned; each page a little more.
  final double turn;

  @override
  Widget build(BuildContext context) => switch (step) {
    WelcomeStep.intro => WelcomePage(
      icon: Icons.blur_circular,
      turn: turn,
      title: 'Welcome to Orbit',
      body:
          'A journal for your mood and the people around you. Log how you '
          'feel and who you spend time with; over time, Orbit shows the '
          'patterns.',
    ),
    WelcomeStep.privacy => WelcomePage(
      icon: Icons.lock_outline,
      turn: turn,
      title: 'Private by design',
      body:
          'Everything stays on this phone. No account, no cloud, no '
          'tracking. Back up to a file whenever you like.',
    ),
    WelcomeStep.widget => WelcomeWidgetPage(turn: turn),
    WelcomeStep.reminders => WelcomeRemindersPage(turn: turn),
    WelcomeStep.start => WelcomePage(
      icon: Icons.favorite_outline,
      turn: turn,
      title: 'Start with one thing',
      body: 'Log how you feel right now, or add someone who matters to you.',
    ),
  };
}
