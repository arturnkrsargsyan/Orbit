import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/router/app_router.gr.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/home_shell/widgets/home_tab.dart';
import 'package:orbit/presentation/interactions/open_interaction_form.dart';

/// The tabs at the side on wide screens, with names, Log interaction above
/// them and Settings below (vault: D039).
class HomeRail extends StatelessWidget {
  const HomeRail({required this.open, required this.onOpen, super.key});

  final HomeTab open;
  final ValueChanged<HomeTab> onOpen;

  /// Near the top, under Log interaction, not in the middle.
  static const double _alignment = -0.9;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      right: false,
      child: NavigationRail(
        selectedIndex: open.index,
        onDestinationSelected: (index) => onOpen(HomeTab.values[index]),
        groupAlignment: _alignment,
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
          for (final tab in HomeTab.values)
            NavigationRailDestination(
              icon: HomeTabIcon(tab: tab, isOpen: false),
              selectedIcon: HomeTabIcon(tab: tab, isOpen: true),
              label: Text(tab.label),
            ),
        ],
      ),
    );
  }
}
