import 'package:get_it/get_it.dart';
import 'package:injectable/injectable.dart' show GetItHelper;
import 'package:orbit_core/orbit_core.dart';
import 'package:orbit_core/src/infrastructure/database/record_stamper.dart';
import 'package:test/test.dart';

void main() {
  late GetIt getIt;
  late OrbitDatabase db;

  setUp(() async {
    getIt = GetIt.asNewInstance();
    db = OrbitDatabase.inMemory();
    getIt.registerSingleton<OrbitDatabase>(db);
    await OrbitCorePackageModule().init(GetItHelper(getIt));
  });
  tearDown(() => db.close());

  test('registers the core services', () {
    expect(getIt<Clock>().nowUtc().isUtc, isTrue);
    expect(getIt<IdGenerator>().newId(), isNotEmpty);
    expect(getIt<ISettingsRepository>(), isNotNull);
  });

  test('registers every repository', () {
    expect(getIt<ITagRepository>(), isNotNull);
    expect(getIt<IPersonRepository>(), isNotNull);
    expect(getIt<IMoodRepository>(), isNotNull);
    expect(getIt<IInteractionRepository>(), isNotNull);
    expect(getIt<IRelationRepository>(), isNotNull);
  });

  test('device identity is ready and stamps every change', () {
    final device = getIt<DeviceIdentity>();
    final stamp = getIt<RecordStamper>().forInsert();
    expect(stamp.change.deviceId, device.id);
    expect(Hlc.parse(stamp.change.hlc).node, device.id);
  });
}
