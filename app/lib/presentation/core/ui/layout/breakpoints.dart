/// Widths where the layout changes (vault: D011 Navigation, D039).
abstract final class OrbitBreakpoints {
  /// From this width the tabs move into a side navigation rail, and sheets
  /// open as centred dialogs.
  static const double navigationRail = 640;

  /// From this width (of the content, beside the rail) Insights cards sit
  /// in two columns: each still as wide as a phone (Stage 09 answers).
  static const double twoColumns = 900;

  /// From this width (of the content, beside the rail) People shows the
  /// list and a person's page side by side (D039).
  static const double listAndDetail = 900;

  /// Reading pages (Today, a person, forms, Settings) stop growing here and
  /// sit in the middle: longer lines are hard to read (D039).
  static const double readable = 720;
}
