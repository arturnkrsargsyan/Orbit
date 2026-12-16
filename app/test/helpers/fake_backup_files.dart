import 'dart:typed_data';
import 'dart:ui';

import 'package:orbit/application/backup/backup_files.dart';

/// A [BackupFiles] with no plugins: records what was shared or saved and
/// hands back [picked] when asked to pick.
class FakeBackupFiles implements BackupFiles {
  FakeBackupFiles({this.canShare = true, this.picked});

  @override
  bool canShare;

  /// What the next pick returns; null acts as cancelling the picker.
  Uint8List? picked;

  /// False acts as closing the share sheet or save dialog.
  bool completes = true;

  /// When set, the next share or save throws it (and clears it).
  Exception? throwNext;

  final List<String> shared = [];
  final List<String> saved = [];
  int picks = 0;

  @override
  Future<bool> share(Uint8List bytes, String fileName, {Rect? origin}) async {
    _maybeThrow();
    if (completes) shared.add(fileName);
    return completes;
  }

  @override
  Future<bool> save(Uint8List bytes, String fileName) async {
    _maybeThrow();
    if (completes) saved.add(fileName);
    return completes;
  }

  @override
  Future<Uint8List?> pick() async {
    picks++;
    return picked;
  }

  void _maybeThrow() {
    final error = throwNext;
    throwNext = null;
    if (error != null) throw error;
  }
}
