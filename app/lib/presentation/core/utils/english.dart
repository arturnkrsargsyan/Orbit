/// Small English word rules the app's sentences need.
abstract final class English {
  /// The plural of a label's last word: boss → bosses, family →
  /// families, friend → friends.
  static String plural(String label) {
    final lower = label.toLowerCase();
    if (RegExp(r'(s|sh|ch|x|z)$').hasMatch(lower)) return '${label}es';
    if (RegExp(r'[^aeiou]y$').hasMatch(lower)) {
      return '${label.substring(0, label.length - 1)}ies';
    }
    return '${label}s';
  }
}
