import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/welcome/welcome_setup_holder/welcome_setup_holder_cubit.dart';
import 'package:orbit/application/welcome/welcome_step.dart';
import 'package:orbit/di/locator.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/welcome/widgets/page_dots.dart';
import 'package:orbit/presentation/welcome/widgets/welcome_next_button.dart';
import 'package:orbit/presentation/welcome/widgets/welcome_reminder_actions.dart';
import 'package:orbit/presentation/welcome/widgets/welcome_start_actions.dart';
import 'package:orbit/presentation/welcome/widgets/welcome_step_page.dart';
import 'package:orbit/presentation/welcome/widgets/welcome_widget_actions.dart';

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

/// Stateful for the page controller and the page on screen.
class _WelcomeScreenState extends State<WelcomeScreen> {
  static const Duration _pageTurn = Duration(milliseconds: 350);

  /// How far each page turns the people in its art from the one before.
  static const double _turnPerPage = 0.15;

  final _pages = PageController();
  int _page = 0;

  /// Read once: what the phone supports doesn't change.
  late final List<WelcomeStep> _steps = context
      .read<WelcomeSetupHolderCubit>()
      .state
      .steps;

  WelcomeStep get _step => _steps[_page];

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _next() => unawaited(
    _pages.nextPage(duration: _pageTurn, curve: Curves.easeOutCubic),
  );

  @override
  Widget build(BuildContext context) {
    final isLast = _step == WelcomeStep.start;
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
                  opacity: isLast ? 0 : 1,
                  child: TextButton(
                    onPressed: isLast
                        ? null
                        : () => unawaited(context.router.maybePop()),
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
                    WelcomeStepPage(step: step, turn: index * _turnPerPage),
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
              child: AnimatedSwitcher(
                duration: Durations.medium2,
                child: switch (_step) {
                  WelcomeStep.intro || WelcomeStep.privacy => WelcomeNextButton(
                    key: const ValueKey('next'),
                    onPressed: _next,
                  ),
                  WelcomeStep.widget => WelcomeWidgetActions(
                    key: const ValueKey(WelcomeStep.widget),
                    onDone: _next,
                  ),
                  WelcomeStep.reminders => WelcomeReminderActions(
                    key: const ValueKey(WelcomeStep.reminders),
                    onDone: _next,
                  ),
                  WelcomeStep.start => const WelcomeStartActions(
                    key: ValueKey(WelcomeStep.start),
                  ),
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
