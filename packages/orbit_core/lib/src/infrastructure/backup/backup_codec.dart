import 'dart:convert';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:cryptography/cryptography.dart';
import 'package:meta/meta.dart';
import 'package:orbit_core/src/domain/core/failure.dart';
import 'package:orbit_core/src/infrastructure/core/guard.dart';

/// What a backup file carries, before it's zipped and maybe encrypted.
@immutable
final class BackupPayload {
  const BackupPayload({
    required this.schemaVersion,
    required this.exportedAt,
    required this.deviceId,
    required this.records,
  });

  /// The database schema the records follow; newer than the app's, and
  /// the app can't read them.
  final int schemaVersion;

  /// UTC milliseconds.
  final int exportedAt;
  final String deviceId;

  /// Table name → rows, column name → value.
  final Map<String, List<Map<String, Object?>>> records;
}

/// How hard the password is stretched into a key. Stored in each file, so
/// files made with other settings still open.
@immutable
final class BackupKdf {
  const BackupKdf({
    required this.memory,
    required this.iterations,
    required this.parallelism,
  });

  /// OWASP's baseline for Argon2id: 19 MiB, 2 passes, 1 lane. About a
  /// third of a second on a PC, a second or so on a phone: fine for a
  /// backup, slow for someone guessing passwords.
  static const BackupKdf standard = BackupKdf(
    memory: 19456,
    iterations: 2,
    parallelism: 1,
  );

  /// Kibibytes.
  final int memory;
  final int iterations;
  final int parallelism;
}

/// Reads and writes `.orbit` files (vault: D007 Backup format): a zip with
/// `manifest.json` (format, version, and how it's encrypted) and either
/// `records.json` or, protected, `records.bin`: the same JSON encrypted
/// with AES-256-GCM under a key stretched from the password by Argon2id.
///
/// The work (JSON, zip, key stretching) runs on another isolate, so the
/// screen stays smooth.
abstract final class BackupCodec {
  static const String format = 'orbit-backup';

  /// This file layout. Bumped only if the layout itself changes; the
  /// records follow the schema version inside.
  static const int version = 1;

  static const String _manifest = 'manifest.json';
  static const String _plain = 'records.json';
  static const String _encrypted = 'records.bin';
  static const int _saltLength = 16;

  /// Ties the ciphertext to this format: a file can't be passed off as
  /// another kind of encrypted data.
  static final List<int> _aad = utf8.encode('$format/$version');

  static Future<Uint8List> encode(
    BackupPayload payload, {
    String? password,
    BackupKdf kdf = BackupKdf.standard,
  }) => Isolate.run(() => _encode(payload, password, kdf));

  /// Fails with [PasswordNeededFailure], [WrongPasswordFailure] or
  /// [InvalidBackupFailure] (thrown as [FailureException]).
  static Future<BackupPayload> decode(Uint8List bytes, {String? password}) =>
      Isolate.run(() => _decode(bytes, password));

  static Future<Uint8List> _encode(
    BackupPayload payload,
    String? password,
    BackupKdf kdf,
  ) async {
    final records = utf8.encode(
      jsonEncode({
        'schemaVersion': payload.schemaVersion,
        'exportedAt': payload.exportedAt,
        'deviceId': payload.deviceId,
        'records': payload.records,
      }),
    );
    final archive = Archive();
    if (password == null) {
      archive
        ..addFile(_json(_manifest, {'format': format, 'version': version}))
        ..addFile(ArchiveFile.bytes(_plain, records));
    } else {
      final random = Random.secure();
      final salt = [for (var i = 0; i < _saltLength; i++) random.nextInt(256)];
      final cipher = AesGcm.with256bits();
      final nonce = cipher.newNonce();
      final key = await _keyFor(password, salt, kdf);
      final box = await cipher.encrypt(
        records,
        secretKey: key,
        nonce: nonce,
        aad: _aad,
      );
      archive
        ..addFile(
          _json(_manifest, {
            'format': format,
            'version': version,
            'protected': true,
            'kdf': {
              'name': 'argon2id',
              'memory': kdf.memory,
              'iterations': kdf.iterations,
              'parallelism': kdf.parallelism,
              'salt': base64Encode(salt),
            },
            'cipher': {'name': 'aes-256-gcm', 'nonce': base64Encode(nonce)},
          }),
        )
        ..addFile(
          ArchiveFile.bytes(_encrypted, [...box.cipherText, ...box.mac.bytes]),
        );
    }
    return Uint8List.fromList(ZipEncoder().encode(archive));
  }

  static Future<BackupPayload> _decode(
    Uint8List bytes,
    String? password,
  ) async {
    final archive = _unzip(bytes);
    final manifest = _manifestOf(archive);
    final version = manifest['version'];
    if (version is! int || version > BackupCodec.version) {
      throw const FailureException(
        InvalidBackupFailure('Made by a newer Orbit', fromNewerApp: true),
      );
    }

    final List<int> records;
    if (manifest['protected'] == true) {
      if (password == null) {
        throw const FailureException(PasswordNeededFailure());
      }
      records = await _decrypt(archive, manifest, password);
    } else {
      records = _entry(archive, _plain);
    }

    try {
      final json = jsonDecode(utf8.decode(records)) as Map<String, Object?>;
      return BackupPayload(
        schemaVersion: json['schemaVersion']! as int,
        exportedAt: json['exportedAt']! as int,
        deviceId: json['deviceId']! as String,
        records: {
          for (final MapEntry(key: table, value: rows)
              in (json['records']! as Map<String, Object?>).entries)
            table: [
              for (final row in rows! as List<Object?>)
                (row! as Map<String, Object?>),
            ],
        },
      );
    } on Object {
      throw const FailureException(InvalidBackupFailure('Damaged records'));
    }
  }

  static Future<List<int>> _decrypt(
    Archive archive,
    Map<String, Object?> manifest,
    String password,
  ) async {
    final BackupKdf kdf;
    final List<int> salt;
    final List<int> nonce;
    try {
      final kdfJson = manifest['kdf']! as Map<String, Object?>;
      final cipherJson = manifest['cipher']! as Map<String, Object?>;
      if (kdfJson['name'] != 'argon2id' ||
          cipherJson['name'] != 'aes-256-gcm') {
        throw const FormatException('Unknown encryption');
      }
      kdf = BackupKdf(
        memory: kdfJson['memory']! as int,
        iterations: kdfJson['iterations']! as int,
        parallelism: kdfJson['parallelism']! as int,
      );
      salt = base64Decode(kdfJson['salt']! as String);
      nonce = base64Decode(cipherJson['nonce']! as String);
    } on Object {
      throw const FailureException(InvalidBackupFailure('Damaged manifest'));
    }

    final sealed = _entry(archive, _encrypted);
    final macLength = AesGcm.aesGcmMac.macLength;
    if (sealed.length < macLength) {
      throw const FailureException(InvalidBackupFailure('Damaged records'));
    }
    final box = SecretBox(
      sealed.sublist(0, sealed.length - macLength),
      nonce: nonce,
      mac: Mac(sealed.sublist(sealed.length - macLength)),
    );
    try {
      return await AesGcm.with256bits().decrypt(
        box,
        secretKey: await _keyFor(password, salt, kdf),
        aad: _aad,
      );
    } on SecretBoxAuthenticationError {
      throw const FailureException(WrongPasswordFailure());
    }
  }

  static Future<SecretKey> _keyFor(
    String password,
    List<int> salt,
    BackupKdf kdf,
  ) => Argon2id(
    memory: kdf.memory,
    iterations: kdf.iterations,
    parallelism: kdf.parallelism,
    hashLength: 32,
  ).deriveKeyFromPassword(password: password, nonce: salt);

  static Archive _unzip(Uint8List bytes) {
    try {
      return ZipDecoder().decodeBytes(bytes);
    } on Object {
      throw const FailureException(InvalidBackupFailure('Not an Orbit backup'));
    }
  }

  static Map<String, Object?> _manifestOf(Archive archive) {
    try {
      final manifest = jsonDecode(
        utf8.decode(_entry(archive, _manifest)),
      ) as Map<String, Object?>;
      if (manifest['format'] != format) throw const FormatException();
      return manifest;
    } on FailureException {
      rethrow;
    } on Object {
      throw const FailureException(InvalidBackupFailure('Not an Orbit backup'));
    }
  }

  static List<int> _entry(Archive archive, String name) {
    final file = archive.findFile(name);
    if (file == null) {
      throw const FailureException(InvalidBackupFailure('Not an Orbit backup'));
    }
    return file.content;
  }

  static ArchiveFile _json(String name, Object json) =>
      ArchiveFile.bytes(name, utf8.encode(jsonEncode(json)));
}
