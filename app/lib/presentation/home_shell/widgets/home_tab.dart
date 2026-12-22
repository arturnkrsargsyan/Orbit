import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/router/app_router.gr.dart';
import 'package:orbit/presentation/core/ui/widgets/ringed_planet_icon.dart';

/// The main tabs, in order (vault: D054 Three tabs and the slim curve).
enum HomeTab {
  today('Today', TodayRoute()),
  people('People', PeopleRoute()),
  insights('Insights', InsightsRoute());

  const HomeTab(this.label, this.route);

  final String label;
  final PageRouteInfo route;
}

/// A tab's icon, outlined, or filled while the tab is open. Size and colour
/// come from the bar or the rail it sits in.
class HomeTabIcon extends StatelessWidget {
  const HomeTabIcon({required this.tab, required this.isOpen, super.key});

  final HomeTab tab;
  final bool isOpen;

  @override
  Widget build(BuildContext context) => switch (tab) {
    HomeTab.today => Icon(isOpen ? Icons.wb_sunny : Icons.wb_sunny_outlined),
    HomeTab.people => RingedPlanetIcon(filled: isOpen),
    HomeTab.insights => Icon(isOpen ? Icons.insights : Icons.insights_outlined),
  };
}
