import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:injectable/injectable.dart';
import 'package:orbit/application/people/photo_picker.dart';

/// [PhotoPicker] through file_picker.
@LazySingleton(as: PhotoPicker)
class PlatformPhotoPicker implements PhotoPicker {
  @override
  Future<Uint8List?> pick() async {
    final files = await FilePicker.pickFiles(
      dialogTitle: 'Choose a photo',
      type: FileType.image,
    );
    return files.isEmpty ? null : files.first.readAsBytes();
  }
}
