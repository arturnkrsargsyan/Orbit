import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/welcome/welcome_setup_holder/welcome_setup_holder_cubit.dart';
import 'package:orbit/di/locator.dart';
import 'package:orbit/presentation/core/router/app_router.gr.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/mood_widget/widget_how_to.dart';
import 'package:orbit/presentation/moods/mood_sheet.dart';
import 'package:orbit/presentation/welcome/widgets/page_dots.dart';
import 'package:orbit/presentation/welcome/widgets/welcome_actions.dart';
import 'package:orbit/presentation/welcome/widgets/welcome_page.dart';
import 'package:orbit/presentation/welcome/widgets/welcome_reminder_choices.dart';
import 'package:orbit/presentation/welcome/widgets/welcome_step.dart';

/// Short pages on first launch: what Orbit is, that it's private, the
/// home-screen widget and reminders on phones, and a first step (vault:
/// D038, D043, D047). Sits on top of Today, so finishing just slides it
/// away.
@RoutePage()
class WelcomeScreen extends StatefulWidget implements AutoRouteWrapper {
  const WelcomeScreen({super.key});

  @override
  Widget wrappedRoute(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider(
        create: (_) => Locator.welcomePerformerCubit..markSeen(),
        lazy: false,
      ),
      BlocProvider(
        create: (_) => Locator.welcomeSetupHolderCubit..load(),
        lazy: false,
      ),
    ],
    child: this,
  );

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  static const Duration _pageTurn = Duration(milliseconds: 350);

  /// How far each page turns the people in its art from the one before.
  static const double _turnPerPage = 0.15;

  final _pages = PageController();
  int _page = 0;

  /// Fixed from the start: what the phone supports doesn't change.
  late final List<WelcomeStep> _steps = () {
    final setup = context.read<WelcomeSetupHolderCubit>().state;
    return [
      WelcomeStep.intro,
      WelcomeStep.privacy,
      if (setup.widgetSupported) WelcomeStep.widget,
      if (setup.remindersSupported) WelcomeStep.reminders,
      WelcomeStep.start,
    ];
  }();

  bool get _isLast => _page == _steps.length - 1;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _next() => unawaited(
    _pages.nextPage(duration: _pageTurn, curve: Curves.easeOutCubic),
  );

  void _close() => unawaited(context.router.maybePop());

  Future<void> _addWidget() async {
    await context.read<WelcomeSetupHolderCubit>().addWidget();
    _next();
  }

  /// Refused: still on to the next page; Settings says how to allow them.
  Future<void> _turnOnReminders() async {
    final allowed = await context
        .read<WelcomeSetupHolderCubit>()
        .turnOnReminders();
    if (!mounted) return;
    if (!allowed) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Notifications are off. You can allow them later in Settings.',
          ),
        ),
      );
    }
    _next();
  }

  /// Back to Today with the mood sheet open.
  Future<void> _logMood() async {
    final router = context.router;
    await router.maybePop();
    final navigator = router.navigatorKey.currentContext;
    if (navigator != null && navigator.mounted) {
      unawaited(showMoodSheet(navigator));
    }
  }

  /// To People, with the form for someone new on top.
  void _addSomeone() => unawaited(
    context.router.replaceAll([
      const HomeShellRoute(children: [PeopleRoute()]),
      PersonFormRoute(),
    ]),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.all(OrbitSpacing.sm),
                child: AnimatedOpacity(
                  duration: Durations.short4,
                  opacity: _isLast ? 0 : 1,
                  child: TextButton(
                    onPressed: _isLast ? null : _close,
                    child: const Text('Skip'),
                  ),
                ),
              ),
            ),
            Expanded(
              child: PageView(
                controller: _pages,
                onPageChanged: (page) => setState(() => _page = page),
                children: [
                  for (final (index, step) in _steps.indexed)
                    _pageFor(step, turn: index * _turnPerPage),
                ],
              ),
            ),
            PageDots(count: _steps.length, current: _page),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                OrbitSpacing.xl,
                OrbitSpacing.xl,
                OrbitSpacing.xl,
                OrbitSpacing.lg,
              ),
              child:
                  BlocBuilder<WelcomeSetupHolderCubit, WelcomeSetupHolderState>(
                    builder: (context, setup) => WelcomeActions(
                      step: _steps[_page],
                      canPin: setup.canPin,
                      anyReminderChosen: setup.reminders.anyOn,
                      onNext: _next,
                      onAddWidget: () => unawaited(_addWidget()),
                      onTurnOnReminders: () => unawaited(_turnOnReminders()),
                      onLogMood: () => unawaited(_logMood()),
                      onAddSomeone: _addSomeone,
                      onClose: _close,
                    ),
                  ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _pageFor(WelcomeStep step, {required double turn}) => switch (step) {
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
    WelcomeStep.widget =>
      BlocBuilder<WelcomeSetupHolderCubit, WelcomeSetupHolderState>(
        builder: (context, setup) => WelcomePage(
          icon: Icons.widgets_outlined,
          turn: turn,
          title: 'Log from your home screen',
          body:
              'Add Orbit’s widget and a mood is one tap away, without '
              'opening the app.'
              '${setup.needsAutostart ? ' On this phone it also needs '
                        'Autostart; Orbit will help with that.' : ''}'
              '${setup.canPin ? '' : '\n\n${widgetHowTo(defaultTargetPlatform)}.'}',
        ),
      ),
    WelcomeStep.reminders => WelcomePage(
      icon: Icons.notifications_none,
      turn: turn,
      title: 'A gentle reminder?',
      body:
          'Orbit can ask how you feel. Never right after you’ve logged; '
          'change or stop them any time in Settings.',
      child: const WelcomeReminderChoices(),
    ),
    WelcomeStep.start => WelcomePage(
      icon: Icons.favorite_outline,
      turn: turn,
      title: 'Start with one thing',
      body: 'Log how you feel right now, or add someone who matters to you.',
    ),
  };
}
