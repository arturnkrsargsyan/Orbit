import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/welcome/welcome_setup_holder/welcome_setup_holder_cubit.dart';
import 'package:orbit/presentation/mood_widget/widget_how_to.dart';
import 'package:orbit/presentation/welcome/widgets/welcome_page.dart';

/// The welcome's page about the home-screen widget (vault: D043).
class WelcomeWidgetPage extends StatelessWidget {
  const WelcomeWidgetPage({required this.turn, super.key});

  final double turn;

  @override
  Widget build(BuildContext context) {
    final setup = context.watch<WelcomeSetupHolderCubit>().state;
    final autostart = setup.needsAutostart
        ? ' On this phone it also needs Autostart; Orbit will help with that.'
        : '';
    // Where it can't be placed when asked, say how to add it by hand.
    final howTo = setup.canPin
        ? ''
        : '\n\n${widgetHowTo(defaultTargetPlatform)}.';
    return WelcomePage(
      icon: Icons.widgets_outlined,
      turn: turn,
      title: 'Log from your home screen',
      body:
          'Add Orbit’s widget and a mood is one tap away, without opening '
          'the app.$autostart$howTo',
    );
  }
}
