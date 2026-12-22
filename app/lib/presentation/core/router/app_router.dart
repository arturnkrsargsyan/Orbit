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
      ],
    ),
    // Above the tabs, so the bottom bar steps aside for a person's page and
    // the form.
    AutoRoute(path: '/people/:personId', page: PersonRoute.page),
    AutoRoute(
      path: '/people/:personId/interactions',
      page: PersonTimelineRoute.page,
    ),
    AutoRoute(path: '/person-form', page: PersonFormRoute.page),
    AutoRoute(path: '/fit-photo', page: PhotoFitRoute.page),
    AutoRoute(path: '/interaction-form', page: InteractionFormRoute.page),
    AutoRoute(path: '/plans', page: PlansRoute.page),
    AutoRoute(path: '/settings', page: SettingsRoute.page),
    AutoRoute(path: '/reminders', page: RemindersRoute.page),
    AutoRoute(path: '/widget', page: WidgetSetupRoute.page),
    AutoRoute(path: '/appearance', page: AppearanceRoute.page),
    AutoRoute(path: '/backup', page: BackupRoute.page),
    AutoRoute(path: '/sync', page: SyncRoute.page),
    AutoRoute(path: '/about', page: AboutRoute.page),
    AutoRoute(path: '/tags', page: TagsRoute.page),
    AutoRoute(path: '/tag-kind', page: TagKindRoute.page),
    AutoRoute(path: '/pair-scan', page: PairScanRoute.page),
    AutoRoute(path: '/welcome', page: WelcomeRoute.page),
    AutoRoute(path: '/theme-preview', page: ThemePreviewRoute.page),
  ];
}
