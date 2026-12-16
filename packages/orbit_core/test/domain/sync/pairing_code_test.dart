import 'package:orbit_core/orbit_core.dart';
import 'package:test/test.dart';

void main() {
  test('a code survives its QR text', () {
    const code = PairingCode(
      deviceId: 'pc',
      deviceName: 'Desk PC',
      addresses: ['192.168.1.20', '10.0.0.5'],
      port: 47820,
      fingerprint: 'ab12',
      secret: 's3cret',
    );
    final back = PairingCode.tryParse(code.toText())!;
    expect(
      (back.deviceId, back.deviceName, back.port, back.fingerprint),
      ('pc', 'Desk PC', 47820, 'ab12'),
    );
    expect(back.addresses, code.addresses);
    expect(back.secret, 's3cret');
  });

  test('any other QR is turned away', () {
    expect(PairingCode.tryParse('https://example.com'), isNull);
    expect(PairingCode.tryParse('orbit-pair:1:not base64!'), isNull);
    expect(PairingCode.tryParse('orbit-pair:1:e30'), isNull);
  });
}
