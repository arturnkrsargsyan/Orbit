import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/di/locator.dart';
import 'package:orbit/presentation/core/router/app_router.gr.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/core/ui/layout/breakpoints.dart';
import 'package:orbit/presentation/core/ui/layout/readable_width.dart';
import 'package:orbit/presentation/core/ui/widgets/page_shortcuts.dart';
import 'package:orbit/presentation/core/ui/widgets/refresh_on_resume.dart';
import 'package:orbit/presentation/interactions/open_interaction_form.dart';
import 'package:orbit/presentation/mood_widget/widget_nudges_host.dart';
import 'package:orbit/presentation/reminders/reminders_host.dart';
import 'package:orbit/presentation/sync/widgets/sync_in_background.dart';

/// The four main tabs: bottom navigation on phones, a side rail on wide
/// screens (vault: D011 Navigation).
@RoutePage()
class HomeShellScreen extends StatelessWidget {
  const HomeShellScreen({super.key});

  static const _tabs = [
    _Tab('Today', Icons.wb_sunny_outlined, Icons.wb_sunny),
    _Tab('People', Icons.people_outline, Icons.people),
    _Tab('Insights', Icons.insights_outlined, Icons.insights),
    _Tab('Map', Icons.bubble_chart_outlined, Icons.bubble_chart),
  ];

  @override
  Widget build(BuildContext context) {
    // Here, not above the app: the shell is under every page and has a
    // Scaffold, so a sync's news, and the widget's questions, always have
    // somewhere to show.
    return WidgetNudgesHost(
      child: RefreshOnResume(
        child: SyncInBackground(
          child: AutoTabsRouter(
            routes: const [
              TodayRoute(),
              PeopleRoute(),
              InsightsRoute(),
              MapRoute(),
            ],
            transitionBuilder: (context, child, animation) =>
                FadeTransition(opacity: animation, child: child),
            // Above both: a mood tapped in a reminder shows on Today.
            builder: (context, child) => BlocProvider(
              create: (_) => Locator.quickMoodPerformerCubit,
              // Reminders inside the tabs: a tapped one switches to Today.
              child: RemindersHost(
                child: PageShortcuts(
                  shortcuts: _shortcuts(context, AutoTabsRouter.of(context)),
                  child: _shell(context, child),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Ctrl+1–4 switch tabs, Ctrl+N logs an interaction (D039).
  static Map<SingleActivator, VoidCallback> _shortcuts(
    BuildContext context,
    TabsRouter tabsRouter,
  ) => {
    for (final (index, key) in const [
      LogicalKeyboardKey.digit1,
      LogicalKeyboardKey.digit2,
      LogicalKeyboardKey.digit3,
      LogicalKeyboardKey.digit4,
    ].indexed)
      SingleActivator(key, control: true): () =>
          tabsRouter.setActiveIndex(index),
    const SingleActivator(LogicalKeyboardKey.keyN, control: true): () =>
        unawaited(openInteractionForm(context)),
  };

  Widget _shell(BuildContext context, Widget child) {
    final tabsRouter = AutoTabsRouter.of(context);
    final isWide =
        MediaQuery.sizeOf(context).width >= OrbitBreakpoints.navigationRail;

    if (isWide) {
      return Scaffold(
        body: Row(
          children: [
            SafeArea(
              right: false,
              child: NavigationRail(
                selectedIndex: tabsRouter.activeIndex,
                onDestinationSelected: tabsRouter.setActiveIndex,
                groupAlignment: -0.9,
                // The one thing to do from anywhere (D039).
                leading: Padding(
                  padding: const EdgeInsets.only(bottom: OrbitSpacing.lg),
                  child: FloatingActionButton(
                    heroTag: null,
                    elevation: 0,
                    tooltip: 'Log interaction',
                    onPressed: () => unawaited(openInteractionForm(context)),
                    child: const Icon(Icons.forum_outlined),
                  ),
                ),
                trailingAtBottom: true,
                trailing: Padding(
                  padding: const EdgeInsets.only(bottom: OrbitSpacing.lg),
                  child: IconButton(
                    tooltip: 'Settings',
                    icon: const Icon(Icons.settings_outlined),
                    onPressed: () => context.router.push(const SettingsRoute()),
                  ),
                ),
                destinations: [
                  for (final tab in _tabs)
                    NavigationRailDestination(
                      icon: Icon(tab.icon),
                      selectedIcon: Icon(tab.selectedIcon),
                      label: Text(tab.label),
                    ),
                ],
              ),
            ),
            const VerticalDivider(width: 1),
            // Reading pages centre themselves in what's left.
            Expanded(child: ReadableWidth(child: child)),
          ],
        ),
      );
    }

    return Scaffold(
      body: ReadableWidth(child: child),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(color: Theme.of(context).dividerTheme.color!),
          ),
        ),
        child: NavigationBar(
          selectedIndex: tabsRouter.activeIndex,
          onDestinationSelected: tabsRouter.setActiveIndex,
          destinations: [
            for (final tab in _tabs)
              NavigationDestination(
                icon: Icon(tab.icon),
                selectedIcon: Icon(tab.selectedIcon),
                label: tab.label,
              ),
          ],
        ),
      ),
    );
  }
}

class _Tab {
  const _Tab(this.label, this.icon, this.selectedIcon);

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}
