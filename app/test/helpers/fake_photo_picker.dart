import 'dart:typed_data';

import 'package:orbit/application/people/photo_picker.dart';

/// Hands back [picked]; null acts as cancelling.
class FakePhotoPicker implements PhotoPicker {
  FakePhotoPicker({this.picked});

  Uint8List? picked;

  @override
  Future<Uint8List?> pick() async => picked;
}
