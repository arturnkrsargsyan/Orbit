import 'package:get_it/get_it.dart';
import 'package:injectable/injectable.dart';
import 'package:orbit/di/injectable.config.dart';
import 'package:orbit_core/orbit_core.dart';

@InjectableInit(
  initializerName: r'$initGetIt',
  preferRelativeImports: false,
  asExtension: false,
  // After: the core module needs the database this app registers first.
  externalPackageModulesAfter: [ExternalModule(OrbitCorePackageModule)],
)
Future<void> configureDependencies() async {
  await $initGetIt(GetIt.instance);
}
