/// Screen widths where the layout changes.
abstract final class OrbitBreakpoints {
  /// From this width the tabs move into a side navigation rail.
  static const double navigationRail = 640;

  /// From this width (of the content, beside the rail) Insights cards sit
  /// in two columns: each still as wide as a phone (Stage 09 answers).
  static const double twoColumns = 900;
}
