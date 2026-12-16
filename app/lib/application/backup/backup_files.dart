import 'dart:typed_data';
import 'dart:ui';

/// Where backup files go and come from: the share sheet, a save dialog and
/// a file picker (vault: D038). Behind an interface, so tests need no
/// plugins.
abstract interface class BackupFiles {
  /// Whether this platform has a share sheet. Windows has only a save
  /// dialog.
  bool get canShare;

  /// Opens the share sheet with the file. True unless the person closed it
  /// without picking anything. [origin] anchors the sheet on iPad.
  Future<bool> share(Uint8List bytes, String fileName, {Rect? origin});

  /// Asks where to save the file and saves it. False when cancelled.
  Future<bool> save(Uint8List bytes, String fileName);

  /// Lets the person pick a backup file; its bytes, or null when cancelled.
  Future<Uint8List?> pick();
}
