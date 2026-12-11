import 'package:auto_route/auto_route.dart';
import 'package:injectable/injectable.dart';
import 'package:orbit/presentation/core/router/app_router.gr.dart';

@singleton
@AutoRouterConfig(replaceInRouteName: 'Screen,Route')
class AppRouter extends RootStackRouter {
  @override
  RouteType get defaultRouteType => const RouteType.adaptive();

  @override
  List<AutoRoute> get routes => [
    AutoRoute(
      path: '/',
      page: HomeShellRoute.page,
      initial: true,
      children: [
        AutoRoute(path: 'today', page: TodayRoute.page, initial: true),
        AutoRoute(path: 'people', page: PeopleRoute.page),
        AutoRoute(path: 'insights', page: InsightsRoute.page),
        AutoRoute(path: 'map', page: MapRoute.page),
      ],
    ),
    AutoRoute(path: '/settings', page: SettingsRoute.page),
    AutoRoute(path: '/theme-preview', page: ThemePreviewRoute.page),
  ];
}
