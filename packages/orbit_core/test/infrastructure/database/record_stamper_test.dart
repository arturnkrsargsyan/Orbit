import 'package:orbit_core/src/domain/core/id_generator.dart';
import 'package:orbit_core/src/domain/sync/device_identity.dart';
import 'package:orbit_core/src/domain/sync/hlc.dart';
import 'package:orbit_core/src/infrastructure/database/record_stamper.dart';
import 'package:orbit_core/testing.dart';
import 'package:test/test.dart';

void main() {
  late FakeClock clock;
  late RecordStamper stamper;

  setUp(() {
    clock = FakeClock(nowUtc: DateTime.utc(2026, 12, 11, 8));
    stamper = RecordStamper(
      clock,
      _CountingIds(),
      HlcClock(clock: clock, node: 'device-a'),
      const DeviceIdentity('device-a'),
    );
  });

  test('forInsert fills ID, times, HLC and device', () {
    final stamp = stamper.forInsert();
    final now = clock.nowUtc().millisecondsSinceEpoch;
    expect(stamp.id, 'id-1');
    expect(stamp.createdAt, now);
    expect(stamp.change.updatedAt, now);
    expect(stamp.change.deviceId, 'device-a');
    expect(Hlc.parse(stamp.change.hlc).node, 'device-a');
  });

  test('each change gets a newer HLC, even in the same millisecond', () {
    final first = Hlc.parse(stamper.forChange().hlc);
    final second = Hlc.parse(stamper.forChange().hlc);
    expect(second > first, isTrue);
  });
}

class _CountingIds implements IdGenerator {
  int _count = 0;

  @override
  String newId() => 'id-${++_count}';
}
