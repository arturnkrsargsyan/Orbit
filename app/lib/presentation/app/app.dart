import 'package:auto_route/auto_route.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/appearance/appearance_holder_cubit.dart';
import 'package:orbit/di/locator.dart';
import 'package:orbit/presentation/app/app_global_providers.dart';
import 'package:orbit/presentation/core/extensions/theme_preference_x.dart';
import 'package:orbit/presentation/core/router/app_router.gr.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/core/ui/layout/readable_width.dart';
import 'package:orbit/presentation/core/ui/widgets/unfocus_on_tap_outside.dart';
import 'package:orbit_core/orbit_core.dart';

class OrbitApp extends StatefulWidget {
  const OrbitApp({this.showWelcome = false, super.key});

  /// First launch: the welcome opens on top of Today (vault: D038).
  final bool showWelcome;

  @override
  State<OrbitApp> createState() => _OrbitAppState();
}

class _OrbitAppState extends State<OrbitApp> {
  // Created once, so changing the theme never resets navigation.
  late final RouterConfig<UrlState> _routerConfig = Locator.appRouter.config(
    // Today underneath from the first frame, so finishing the welcome
    // only slides it away.
    deepLinkBuilder: widget.showWelcome
        ? (_) => const DeepLink([HomeShellRoute(), WelcomeRoute()])
        : null,
  );

  @override
  Widget build(BuildContext context) {
    return AppGlobalProviders(
      child:
          BlocSelector<
            AppearanceHolderCubit,
            AppearanceHolderState,
            ThemePreference
          >(
            selector: (state) => state.theme,
            builder: (context, theme) => MaterialApp.router(
              title: 'Orbit',
              debugShowCheckedModeBanner: false,
              theme: OrbitTheme.light(),
              darkTheme: OrbitTheme.dark(),
              themeMode: theme.themeMode,
              routerConfig: _routerConfig,
              // Above every route, sheets and dialogs included. Pages above
              // the tabs read at the width of the window.
              builder: (context, child) => UnfocusOnTapOutside(
                child: ReadableWidth(child: child ?? const SizedBox.shrink()),
              ),
            ),
          ),
    );
  }
}
