import 'package:orbit_core/src/domain/core/failure.dart';

/// The first exchange on a connection, before sync (vault: D041): the
/// phone pairs with the code's secret, or shows its token.
abstract final class SyncHandshake {
  /// Where the PC accepts sync connections.
  static const String path = '/sync';

  static const String pair = 'pair';
  static const String auth = 'auth';
  static const String _paired = 'paired';
  static const String _welcome = 'welcome';
  static const String _denied = 'denied';

  static Map<String, Object?> pairing({
    required String deviceId,
    required String deviceName,
    required String secret,
  }) => {
    'type': pair,
    'deviceId': deviceId,
    'deviceName': deviceName,
    'secret': secret,
  };

  static Map<String, Object?> authenticating({
    required String deviceId,
    required String token,
  }) => {'type': auth, 'deviceId': deviceId, 'token': token};

  static Map<String, Object?> paired({
    required String deviceId,
    required String deviceName,
    required String token,
  }) => {
    'type': _paired,
    'deviceId': deviceId,
    'deviceName': deviceName,
    'token': token,
  };

  static Map<String, Object?> welcome({
    required String deviceId,
    required String deviceName,
  }) => {'type': _welcome, 'deviceId': deviceId, 'deviceName': deviceName};

  static Map<String, Object?> denied(SyncConnectionProblem problem) => {
    'type': _denied,
    'problem': problem.name,
  };

  /// The PC's answer: its id and name (and token when pairing), or the
  /// problem it denied with.
  static ({String deviceId, String deviceName, String? token})? accepted(
    Map<String, Object?> json,
  ) => switch (json) {
    {
      'type': _paired || _welcome,
      'deviceId': final String deviceId,
      'deviceName': final String deviceName,
    } =>
      (
        deviceId: deviceId,
        deviceName: deviceName,
        token: json['token'] as String?,
      ),
    _ => null,
  };

  static SyncConnectionProblem deniedWith(Map<String, Object?> json) =>
      SyncConnectionProblem.values.asNameMap()[json['problem']] ??
      SyncConnectionProblem.lost;
}
