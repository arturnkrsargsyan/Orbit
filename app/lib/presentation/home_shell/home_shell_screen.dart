import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/di/locator.dart';
import 'package:orbit/presentation/core/ui/layout/breakpoints.dart';
import 'package:orbit/presentation/core/ui/layout/readable_width.dart';
import 'package:orbit/presentation/core/ui/widgets/page_shortcuts.dart';
import 'package:orbit/presentation/core/ui/widgets/refresh_on_resume.dart';
import 'package:orbit/presentation/home_shell/widgets/curved_nav_bar.dart';
import 'package:orbit/presentation/home_shell/widgets/home_rail.dart';
import 'package:orbit/presentation/home_shell/widgets/home_tab.dart';
import 'package:orbit/presentation/interactions/open_interaction_form.dart';
import 'package:orbit/presentation/mood_widget/widget_nudges_host.dart';
import 'package:orbit/presentation/reminders/reminders_host.dart';
import 'package:orbit/presentation/sync/widgets/sync_in_background.dart';

/// The main tabs: a curved bar at the bottom on phones, a side rail on wide
/// screens (vault: D054 Three tabs and the slim curve).
@RoutePage()
class HomeShellScreen extends StatelessWidget {
  const HomeShellScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Here, not above the app: the shell is under every page and has a
    // Scaffold, so a sync's news, and the widget's questions, always have
    // somewhere to show.
    return WidgetNudgesHost(
      child: RefreshOnResume(
        child: SyncInBackground(
          child: AutoTabsRouter(
            routes: [for (final tab in HomeTab.values) tab.route],
            transitionBuilder: (context, child, animation) =>
                FadeTransition(opacity: animation, child: child),
            // Above both: a mood tapped in a reminder shows on Today.
            builder: (context, child) => BlocProvider(
              create: (_) => Locator.quickMoodPerformerCubit,
              // Reminders inside the tabs: a tapped one switches to Today.
              child: RemindersHost(child: _HomeShell(child: child)),
            ),
          ),
        ),
      ),
    );
  }
}

/// The open tab's page with the bar under it or the rail beside it.
class _HomeShell extends StatelessWidget {
  const _HomeShell({required this.child});

  final Widget child;

  static const _digits = [
    LogicalKeyboardKey.digit1,
    LogicalKeyboardKey.digit2,
    LogicalKeyboardKey.digit3,
  ];

  @override
  Widget build(BuildContext context) {
    final router = AutoTabsRouter.of(context);
    final open = HomeTab.values[router.activeIndex];
    void onOpen(HomeTab tab) => router.setActiveIndex(tab.index);
    final isWide =
        MediaQuery.sizeOf(context).width >= OrbitBreakpoints.navigationRail;

    return PageShortcuts(
      // Ctrl+1–3 switch tabs, Ctrl+N logs an interaction (D039).
      shortcuts: {
        for (final tab in HomeTab.values)
          SingleActivator(_digits[tab.index], control: true): () => onOpen(tab),
        const SingleActivator(LogicalKeyboardKey.keyN, control: true): () =>
            unawaited(openInteractionForm(context)),
      },
      child: isWide
          ? Scaffold(
              body: Row(
                children: [
                  HomeRail(open: open, onOpen: onOpen),
                  const VerticalDivider(width: 1),
                  // Reading pages centre themselves in what's left.
                  Expanded(child: ReadableWidth(child: child)),
                ],
              ),
            )
          : Scaffold(
              body: ReadableWidth(child: child),
              bottomNavigationBar: CurvedNavBar(open: open, onOpen: onOpen),
            ),
    );
  }
}
