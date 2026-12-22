import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:orbit_core/src/domain/tags/tag_kind.dart';

part 'tag.freezed.dart';

/// A shared label (vault: D004 Labels as tags with kinds).
@freezed
abstract class Tag with _$Tag {
  const factory Tag({
    required String id,
    required TagKind kind,
    required String label,

    /// A connection label that goes both ways: "Sona and Narek are
    /// friends" (vault: D050). Always false for other kinds.
    @Default(false) bool mutual,
  }) = _Tag;
}

/// Tag label rules: trimmed, inner spaces collapsed, matched ignoring case.
abstract final class TagLabel {
  static final RegExp _spaces = RegExp(r'\s+');

  static String normalise(String label) =>
      label.trim().replaceAll(_spaces, ' ');

  /// The key two labels are compared by.
  static String matchKey(String label) => normalise(label).toLowerCase();
}
