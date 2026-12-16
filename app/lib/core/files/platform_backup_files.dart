import 'dart:ui';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';
import 'package:orbit/application/backup/backup_files.dart';
import 'package:orbit_core/orbit_core.dart';
import 'package:share_plus/share_plus.dart';

/// [BackupFiles] through share_plus and file_picker.
@LazySingleton(as: BackupFiles)
class PlatformBackupFiles implements BackupFiles {
  /// No platform knows `.orbit`, so it's sent as plain bytes.
  static const String _mimeType = 'application/octet-stream';

  @override
  bool get canShare => switch (defaultTargetPlatform) {
    TargetPlatform.android ||
    TargetPlatform.iOS ||
    TargetPlatform.macOS => true,
    _ => false,
  };

  /// Phones don't know the `.orbit` extension, so filtering by it would
  /// grey out the file; there any file can be picked and the backup check
  /// says if it's not one. Desktops filter by extension.
  bool get _filtersByExtension => switch (defaultTargetPlatform) {
    TargetPlatform.windows ||
    TargetPlatform.linux ||
    TargetPlatform.macOS => true,
    _ => false,
  };

  @override
  Future<bool> share(Uint8List bytes, String fileName, {Rect? origin}) async {
    final result = await SharePlus.instance.share(
      ShareParams(
        files: [XFile.fromData(bytes, mimeType: _mimeType, name: fileName)],
        fileNameOverrides: [fileName],
        sharePositionOrigin: origin,
      ),
    );
    return result.status != ShareResultStatus.dismissed;
  }

  @override
  Future<bool> save(Uint8List bytes, String fileName) async {
    const extensions = [BackupFile.extension];
    final saved = await FilePicker.saveFile(
      fileName: fileName,
      bytes: bytes,
      mimeType: _mimeType,
      dialogTitle: 'Save backup',
      darwinOptions: const DarwinOptions(saveExtensions: extensions),
      windowsOptions: const WindowsOptions(saveExtensions: extensions),
      linuxOptions: const LinuxOptions(saveExtensions: extensions),
    );
    return saved != null;
  }

  @override
  Future<Uint8List?> pick() async {
    final files = await FilePicker.pickFiles(
      dialogTitle: 'Pick a backup',
      type: _filtersByExtension ? FileType.custom : FileType.any,
      allowedExtensions: _filtersByExtension
          ? const [BackupFile.extension]
          : null,
    );
    if (files.isEmpty) return null;
    return files.first.readAsBytes();
  }
}
