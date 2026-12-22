import 'dart:typed_data';

/// What saving a person does to their photo (vault: D059). The form keeps
/// it apart from the other fields, so saving a name never rewrites, or
/// needs to load, the picture.
sealed class PhotoEdit {
  const PhotoEdit();
}

/// Leaves the photo, or its absence, as it is.
final class PhotoUnchanged extends PhotoEdit {
  const PhotoUnchanged();
}

/// Gives them this photo instead of any before.
final class PhotoSet extends PhotoEdit {
  const PhotoSet(this.jpeg);

  final Uint8List jpeg;
}

final class PhotoRemoved extends PhotoEdit {
  const PhotoRemoved();
}

abstract final class PersonPhoto {
  /// The largest picture taken: many times what a photo of the app's size
  /// needs, and small enough for one to never fill a sync message.
  static const int maxBytes = 256 * 1024;
}
