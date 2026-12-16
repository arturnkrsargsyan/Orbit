import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/di/locator.dart';
import 'package:orbit/presentation/core/router/app_router.gr.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/moods/mood_sheet.dart';
import 'package:orbit/presentation/welcome/widgets/page_dots.dart';
import 'package:orbit/presentation/welcome/widgets/welcome_page.dart';

/// Three short pages on first launch: what Orbit is, that it's private,
/// and a first step (vault: D038). Sits on top of Today, so finishing just
/// slides it away.
@RoutePage()
class WelcomeScreen extends StatefulWidget implements AutoRouteWrapper {
  const WelcomeScreen({super.key});

  @override
  Widget wrappedRoute(BuildContext context) => BlocProvider(
    create: (_) => Locator.welcomePerformerCubit..markSeen(),
    lazy: false,
    child: this,
  );

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  static const int _pageCount = 3;
  static const Duration _pageTurn = Duration(milliseconds: 350);

  final _pages = PageController();
  int _page = 0;

  bool get _isLast => _page == _pageCount - 1;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _next() => unawaited(
    _pages.nextPage(duration: _pageTurn, curve: Curves.easeOutCubic),
  );

  void _close() => unawaited(context.router.maybePop());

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
                children: const [
                  WelcomePage(
                    icon: Icons.blur_circular,
                    turn: 0,
                    title: 'Welcome to Orbit',
                    body:
                        'A journal for your mood and the people around you. '
                        'Log how you feel and who you spend time with; over '
                        'time, Orbit shows the patterns.',
                  ),
                  WelcomePage(
                    icon: Icons.lock_outline,
                    turn: 0.15,
                    title: 'Private by design',
                    body:
                        'Everything stays on this phone. No account, no '
                        'cloud, no tracking. Back up to a file whenever you '
                        'like.',
                  ),
                  WelcomePage(
                    icon: Icons.favorite_outline,
                    turn: 0.3,
                    title: 'Start with one thing',
                    body:
                        'Log how you feel right now, or add someone who '
                        'matters to you.',
                  ),
                ],
              ),
            ),
            PageDots(count: _pageCount, current: _page),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                OrbitSpacing.xl,
                OrbitSpacing.xl,
                OrbitSpacing.xl,
                OrbitSpacing.lg,
              ),
              child: AnimatedSwitcher(
                duration: Durations.medium2,
                child: _isLast
                    ? Column(
                        key: const ValueKey('start'),
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          FilledButton(
                            onPressed: () => unawaited(_logMood()),
                            child: const Text('Log your first mood'),
                          ),
                          const SizedBox(height: OrbitSpacing.sm),
                          OutlinedButton(
                            onPressed: _addSomeone,
                            child: const Text('Add someone'),
                          ),
                          TextButton(
                            onPressed: _close,
                            child: const Text('Just look around'),
                          ),
                        ],
                      )
                    : SizedBox(
                        key: const ValueKey('next'),
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: _next,
                          child: const Text('Next'),
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
