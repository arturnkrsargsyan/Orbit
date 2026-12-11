import 'package:get_it/get_it.dart';
import 'package:orbit/application/appearance/appearance_holder_cubit.dart';
import 'package:orbit/presentation/core/router/app_router.dart';
import 'package:orbit_core/orbit_core.dart';

/// Typed access to registered dependencies.
abstract final class Locator {
  static final GetIt _getIt = GetIt.I;

  // Core services
  static Clock get clock => _getIt<Clock>();

  // Navigation
  static AppRouter get appRouter => _getIt<AppRouter>();

  // Cubits
  static AppearanceHolderCubit get appearanceHolderCubit =>
      _getIt<AppearanceHolderCubit>();
}
