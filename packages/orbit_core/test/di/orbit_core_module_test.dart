import 'package:get_it/get_it.dart';
import 'package:injectable/injectable.dart' show GetItHelper;
import 'package:orbit_core/orbit_core.dart';
import 'package:test/test.dart';

void main() {
  late GetIt getIt;

  setUp(() => getIt = GetIt.asNewInstance());

  test('the core module registers a Clock', () async {
    await OrbitCorePackageModule().init(GetItHelper(getIt));

    expect(getIt<Clock>().nowUtc().isUtc, isTrue);
  });
}
