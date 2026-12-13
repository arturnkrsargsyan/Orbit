/// Words for connections (vault: D005 Relations as sentences).
abstract final class RelationLabels {
  /// "Ben’s". English adds ’s even after an s ("James’s"), which also
  /// keeps the rule simple.
  static String possessive(String name) => '$name’s';

  /// "Ani is Ben’s sister": the same sentence on both people's pages.
  static String sentence(String from, String to, String label) =>
      '$from is ${possessive(to)} $label';
}
