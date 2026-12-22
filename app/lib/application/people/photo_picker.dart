import 'dart:typed_data';

/// Lets you choose a picture on this device. Behind an interface, so tests
/// need no plugins.
abstract interface class PhotoPicker {
  /// The chosen file's bytes, in whatever format it has; null when
  /// cancelled.
  Future<Uint8List?> pick();
}
