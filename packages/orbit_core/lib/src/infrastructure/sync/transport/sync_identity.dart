import 'dart:convert';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:basic_utils/basic_utils.dart';
import 'package:injectable/injectable.dart';
import 'package:meta/meta.dart';
import 'package:orbit_core/src/infrastructure/settings/settings_store.dart';
import 'package:pointycastle/digests/sha256.dart';

/// The PC's TLS certificate and key, and the fingerprint phones pin
/// (vault: D041).
@immutable
final class SyncIdentity {
  const SyncIdentity({required this.certificatePem, required this.keyPem});

  final String certificatePem;
  final String keyPem;

  String get fingerprint =>
      SyncHashes.fingerprint(SyncHashes.derOf(certificatePem));
}

/// Keeps the PC's [SyncIdentity] in local settings, making it the first
/// time it's needed.
@lazySingleton
class SyncIdentityStore {
  SyncIdentityStore(this._store);

  final SettingsStore _store;

  /// Long enough never to expire in use: the fingerprint, not a date, is
  /// what phones trust.
  static const int _validDays = 100 * 365;

  Future<SyncIdentity> loadOrCreate() async {
    final certificate = await _store.read(SettingKeys.syncCertificate);
    final key = await _store.read(SettingKeys.syncPrivateKey);
    if (certificate != null && key != null) {
      return SyncIdentity(certificatePem: certificate, keyPem: key);
    }
    // Key generation takes a moment of CPU: keep it off the UI isolate.
    final made = await Isolate.run(_create);
    await _store.write(SettingKeys.syncCertificate, made.certificatePem);
    await _store.write(SettingKeys.syncPrivateKey, made.keyPem);
    return made;
  }

  static SyncIdentity _create() {
    final pair = CryptoUtils.generateEcKeyPair();
    final privateKey = pair.privateKey as ECPrivateKey;
    final csr = X509Utils.generateEccCsrPem(
      {'CN': 'Orbit'},
      privateKey,
      pair.publicKey as ECPublicKey,
    );
    return SyncIdentity(
      certificatePem: X509Utils.generateSelfSignedCertificate(
        privateKey,
        csr,
        _validDays,
      ),
      keyPem: CryptoUtils.encodeEcPrivateKeyToPem(privateKey),
    );
  }
}

/// SHA-256 helpers for certificates, secrets and tokens. Synchronous: the
/// TLS certificate check can't wait.
abstract final class SyncHashes {
  /// Hex SHA-256 of a certificate's DER bytes.
  static String fingerprint(List<int> der) =>
      _hex(SHA256Digest().process(Uint8List.fromList(der)));

  /// Hex SHA-256 of [text], so tokens aren't kept as they are.
  static String ofText(String text) =>
      _hex(SHA256Digest().process(utf8.encode(text)));

  /// The DER bytes inside a PEM certificate.
  static Uint8List derOf(String pem) => base64.decode(
    pem
        .replaceAll(RegExp('-----[^-]+-----'), '')
        .replaceAll(RegExp(r'\s'), ''),
  );

  /// A new random secret or token: [bytes] random bytes, URL-safe text.
  static String randomSecret({int bytes = 32}) {
    final random = Random.secure();
    return base64Url
        .encode([for (var i = 0; i < bytes; i++) random.nextInt(256)])
        .replaceAll('=', '');
  }

  static String _hex(Uint8List bytes) =>
      [for (final b in bytes) b.toRadixString(16).padLeft(2, '0')].join();
}
