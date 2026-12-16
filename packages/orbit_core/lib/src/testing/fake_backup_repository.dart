import 'dart:async';
import 'dart:typed_data';

import 'package:fpdart/fpdart.dart';
import 'package:orbit_core/src/domain/backup/backup.dart';
import 'package:orbit_core/src/domain/backup/i_backup_repository.dart';
import 'package:orbit_core/src/domain/core/clock.dart';
import 'package:orbit_core/src/domain/core/failure.dart';
import 'package:orbit_core/src/domain/core/result.dart';
import 'package:orbit_core/src/testing/fake_clock.dart';

/// An [IBackupRepository] that opens one made-up backup: [preview], locked
/// with [password] when set, merging to [summary].
class FakeBackupRepository implements IBackupRepository {
  FakeBackupRepository({
    BackupPreview? preview,
    this.password,
    this.summary = const MergeSummary(added: 3, updated: 1, alreadyHad: 10),
    this.lastExport,
    Clock? clock,
  }) : preview = preview ?? defaultPreview,
       _clock = clock ?? FakeClock();

  static final BackupPreview defaultPreview = BackupPreview(
    exportedAt: DateTime.utc(2026, 1, 1, 10),
    fromThisDevice: false,
    protected: false,
    counts: const BackupCounts(
      moods: 1200,
      people: 60,
      interactions: 300,
      relations: 12,
      plans: 0,
      tags: 40,
    ),
  );

  BackupPreview preview;

  /// The backup's password; null when it isn't protected.
  String? password;
  MergeSummary summary;
  DateTime? lastExport;
  final Clock _clock;

  /// When set, the next call of that kind fails with it (and clears it).
  Failure? failExport;
  Failure? failOpen;
  Failure? failMerge;

  /// The password of each export, in order (null for unprotected).
  final List<String?> exports = [];
  int merges = 0;

  final _lastExportChanges = StreamController<DateTime?>.broadcast();

  @override
  FutureResult<Uint8List> export({String? password}) async {
    final failure = failExport;
    failExport = null;
    if (failure != null) return Left(failure);
    exports.add(password);
    return Right(Uint8List.fromList([1, 2, 3]));
  }

  @override
  FutureResult<BackupContents> open(Uint8List bytes, {String? password}) async {
    final failure = failOpen;
    failOpen = null;
    if (failure != null) return Left(failure);
    final locked = this.password;
    if (locked != null && password == null) {
      return const Left(PasswordNeededFailure());
    }
    if (locked != null && password != locked) {
      return const Left(WrongPasswordFailure());
    }
    return Right(
      BackupContents(
        preview: BackupPreview(
          exportedAt: preview.exportedAt,
          fromThisDevice: preview.fromThisDevice,
          protected: locked != null,
          counts: preview.counts,
        ),
        records: const {},
      ),
    );
  }

  @override
  FutureResult<MergeSummary> merge(BackupContents contents) async {
    final failure = failMerge;
    failMerge = null;
    if (failure != null) return Left(failure);
    merges++;
    return Right(summary);
  }

  @override
  /// A controller, not `async*`: cancelling must complete.
  Stream<DateTime?> watchLastExport() {
    late final StreamController<DateTime?> controller;
    StreamSubscription<DateTime?>? changes;
    controller = StreamController<DateTime?>(
      onListen: () {
        changes = _lastExportChanges.stream.listen(controller.add);
        controller.add(lastExport);
      },
      onCancel: () async {
        await changes?.cancel();
        await controller.close();
      },
    );
    return controller.stream;
  }

  @override
  FutureResult<Unit> recordExport() async {
    lastExport = _clock.nowUtc();
    _lastExportChanges.add(lastExport);
    return const Right(unit);
  }
}
