import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

/// The photos on the map's dots, ready to paint: a painter can't wait for
/// an image, so these load ahead and ask for a repaint as they arrive.
class MapPhotos extends ChangeNotifier {
  /// Pixels across: sharp on the biggest dot at the usual zoom, without a
  /// crowd of photos filling a phone's memory.
  static const int _pixels = 192;

  final Map<String, _Loading> _photos = {};

  /// The photo of [personId], once loaded.
  ui.Image? operator [](String personId) => _photos[personId]?.image?.image;

  /// Loads [photos] (by person ID) and lets go of all others.
  void show(Map<String, ImageProvider> photos) {
    for (final id in [..._photos.keys]) {
      if (_photos[id]!.photo != photos[id]) _photos.remove(id)!.dispose();
    }
    for (final MapEntry(key: id, value: photo) in photos.entries) {
      _photos.putIfAbsent(id, () => _Loading(photo, _pixels, notifyListeners));
    }
  }

  @override
  void dispose() {
    for (final loading in _photos.values) {
      loading.dispose();
    }
    _photos.clear();
    super.dispose();
  }
}

/// One photo on its way.
class _Loading {
  _Loading(this.photo, int pixels, VoidCallback onLoaded) {
    _stream = ResizeImage(
      photo,
      width: pixels,
      height: pixels,
    ).resolve(ImageConfiguration.empty);
    _listener = ImageStreamListener(
      (loaded, _) {
        image?.dispose();
        image = loaded;
        onLoaded();
      },
      // Their initials stay.
      onError: (_, _) {},
    );
    _stream.addListener(_listener);
  }

  final ImageProvider photo;
  late final ImageStream _stream;
  late final ImageStreamListener _listener;
  ImageInfo? image;

  void dispose() {
    _stream.removeListener(_listener);
    image?.dispose();
  }
}
