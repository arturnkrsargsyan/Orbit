import 'package:orbit/presentation/core/utils/english.dart';

/// Words for connections (vault: D005 Relations as sentences, D050
/// Both-ways connections).
abstract final class RelationLabels {
  /// "Ben’s". English adds ’s even after an s ("James’s"), which also
  /// keeps the rule simple.
  static String possessive(String name) => '$name’s';

  /// A connection's sentence in four pieces, so the two names can be
  /// styled: "Ani" " is " "Ben’s" " sister", or, for a label that goes
  /// both ways, "Sona" " and " "Narek" " are friends".
  static ({String first, String joiner, String second, String rest}) parts(
    String from,
    String to,
    String label, {
    required bool mutual,
  }) => mutual
      ? (
          first: from,
          joiner: ' and ',
          second: to,
          rest: ' are ${English.plural(label)}',
        )
      : (first: from, joiner: ' is ', second: possessive(to), rest: ' $label');

  /// "Ani is Ben’s sister", "Sona and Narek are friends": the same
  /// sentence on both people's pages.
  static String sentence(
    String from,
    String to,
    String label, {
    bool mutual = false,
  }) {
    final p = parts(from, to, label, mutual: mutual);
    return '${p.first}${p.joiner}${p.second}${p.rest}';
  }
}
