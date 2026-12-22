import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// A person's photo from the database. Flutter's image cache keeps and
/// drops these like any other image; a new [version] is a new image, so a
/// changed photo never shows the old one.
@immutable
class PersonPhotoImage extends ImageProvider<PersonPhotoImage> {
  const PersonPhotoImage({
    required this.personId,
    required this.version,
    required this.load,
  });

  final String personId;
  final String version;
  final Future<Uint8List?> Function(String personId) load;

  @override
  Future<PersonPhotoImage> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(
    PersonPhotoImage key,
    ImageDecoderCallback decode,
  ) => MultiFrameImageStreamCompleter(codec: _codec(decode), scale: 1);

  Future<ui.Codec> _codec(ImageDecoderCallback decode) async {
    final jpeg = await load(personId);
    if (jpeg == null) {
      // Not kept as failed: it may be there the next time it's asked for.
      scheduleMicrotask(() => PaintingBinding.instance.imageCache.evict(this));
      throw StateError('No photo of $personId');
    }
    return decode(await ui.ImmutableBuffer.fromUint8List(jpeg));
  }

  @override
  bool operator ==(Object other) =>
      other is PersonPhotoImage &&
      other.personId == personId &&
      other.version == version;

  @override
  int get hashCode => Object.hash(personId, version);
}
