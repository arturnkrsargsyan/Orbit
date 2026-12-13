import 'package:material_ui/material_ui.dart';

/// A text field's `buildCounter` that shows "720 / 800" only near the
/// limit: until then a counter is just noise under the text.
Widget? softCounter(
  BuildContext context, {
  required int currentLength,
  required bool isFocused,
  required int? maxLength,
}) {
  final max = maxLength;
  if (max == null || currentLength < max - _room) return null;
  return Text('$currentLength / $max');
}

/// The counter appears for the last this-many characters: about two lines,
/// enough warning to wrap up the thought.
const int _room = 100;
