import 'dart:convert';

import 'package:orbit_core/orbit_core.dart';
import 'package:test/test.dart';

void main() {
  SyncMessage roundTrip(SyncMessage message) => SyncMessage.fromJson(
    jsonDecode(jsonEncode(message.toJson())) as Map<String, Object?>,
  );

  test('every message survives JSON', () {
    const hello = SyncHello(
      deviceId: 'phone',
      deviceName: 'Phone',
      schemaVersion: 1,
      sentAt: 1000,
      since: 7,
    );
    final back = roundTrip(hello) as SyncHello;
    expect(
      (back.deviceId, back.deviceName, back.schemaVersion, back.sentAt),
      ('phone', 'Phone', 1, 1000),
    );
    expect(back.since, 7);

    const changes = SyncChanges({
      'people': [
        {'id': 'p1', 'name': 'Anna', 'deleted_at': null, 'closeness': 5},
      ],
    });
    final records = (roundTrip(changes) as SyncChanges).records;
    expect(records, changes.records);
    expect(changes.length, 1);

    expect((roundTrip(const SyncDone(upTo: 9)) as SyncDone).upTo, 9);
    expect((roundTrip(const SyncAck(upTo: 9)) as SyncAck).upTo, 9);
  });

  test('anything else is refused', () {
    final Matcher refused = throwsA(isA<FormatException>());
    expect(() => SyncMessage.fromJson(const {'type': 'gossip'}), refused);
    expect(() => SyncMessage.fromJson(const {'type': 'done'}), refused);
    expect(
      () => SyncMessage.fromJson(const {'type': 'done', 'upTo': 'nine'}),
      refused,
    );
    expect(
      () => SyncMessage.fromJson(const {
        'type': 'changes',
        'records': {
          'people': [
            {'score': 1.5},
          ],
        },
      }),
      refused,
    );
    expect(
      () => SyncMessage.fromJson(const {
        'type': 'changes',
        'records': {'people': 'all of them'},
      }),
      refused,
    );
  });
}
