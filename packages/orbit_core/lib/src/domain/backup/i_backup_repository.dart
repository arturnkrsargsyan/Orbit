import 'dart:typed_data';

import 'package:fpdart/fpdart.dart';
import 'package:orbit_core/src/domain/backup/backup.dart';
import 'package:orbit_core/src/domain/core/failure.dart';
import 'package:orbit_core/src/domain/core/result.dart';

/// Export everything to one `.orbit` file and merge one back (vault: D007
/// Backup format, D038).
abstract interface class IBackupRepository {
  /// Everything you logged, deleted records included so deletes carry over,
  /// as the bytes of a `.orbit` file. Encrypted when [password] is given.
  FutureResult<Uint8List> export({String? password});

  /// Opens a `.orbit` file for a preview. Fails with
  /// [PasswordNeededFailure] when it's protected and [password] is null,
  /// [WrongPasswordFailure], or [InvalidBackupFailure].
  FutureResult<BackupContents> open(Uint8List bytes, {String? password});

  /// Merges [contents] in: per record, the newer edit wins (vault: D009);
  /// deletes carry over. Merging the same backup twice changes nothing.
  FutureResult<MergeSummary> merge(BackupContents contents);

  /// When a backup last left the app (shared or saved); null if never.
  Stream<DateTime?> watchLastExport();

  /// Notes that a backup was just shared or saved.
  FutureResult<Unit> recordExport();
}
