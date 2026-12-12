/// Optional free text as stored: trimmed, and `null` when blank.
String? cleanText(String? text) {
  final trimmed = text?.trim();
  return trimmed == null || trimmed.isEmpty ? null : trimmed;
}
