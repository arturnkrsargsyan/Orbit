import 'dart:convert';

import 'package:meta/meta.dart';

/// What the PC's QR code carries for pairing (vault: D041): where to find
/// it, how to know it's really it, and a one-time secret proving the phone
/// saw the code.
@immutable
final class PairingCode {
  const PairingCode({
    required this.deviceId,
    required this.deviceName,
    required this.addresses,
    required this.port,
    required this.fingerprint,
    required this.secret,
  });

  /// Marks Orbit's codes, so any other QR is turned away.
  static const String _prefix = 'orbit-pair:1:';

  final String deviceId;
  final String deviceName;

  /// The PC's IPv4 addresses on its networks.
  final List<String> addresses;
  final int port;

  /// SHA-256 of the PC's certificate, hex; the phone accepts only that one.
  final String fingerprint;
  final String secret;

  /// The text for the QR code.
  String toText() =>
      _prefix +
      base64Url.encode(
        utf8.encode(
          jsonEncode({
            'id': deviceId,
            'name': deviceName,
            'addresses': addresses,
            'port': port,
            'fingerprint': fingerprint,
            'secret': secret,
          }),
        ),
      );

  /// Reads [text] from a QR code; null when it isn't an Orbit pairing code.
  static PairingCode? tryParse(String text) {
    if (!text.startsWith(_prefix)) return null;
    try {
      final json = jsonDecode(
        utf8.decode(base64Url.decode(text.substring(_prefix.length))),
      ) as Map<String, Object?>;
      return PairingCode(
        deviceId: json['id']! as String,
        deviceName: json['name']! as String,
        addresses: [for (final a in json['addresses']! as List) a as String],
        port: json['port']! as int,
        fingerprint: json['fingerprint']! as String,
        secret: json['secret']! as String,
      );
    } on Object {
      return null;
    }
  }
}
