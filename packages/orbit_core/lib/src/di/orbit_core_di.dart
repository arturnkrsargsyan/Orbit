import 'package:injectable/injectable.dart';

/// Generates `OrbitCorePackageModule`, which the app registers through
/// `externalPackageModulesBefore` in its own `@InjectableInit`.
@InjectableInit.microPackage()
void initOrbitCoreMicroPackage() {}
