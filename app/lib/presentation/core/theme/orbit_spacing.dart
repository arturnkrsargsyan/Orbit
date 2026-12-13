/// Spacing steps, on a 4-point grid.
abstract final class OrbitSpacing {
  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
  static const double xxxl = 48;

  /// Horizontal padding of a screen's content.
  static const double screen = 20;

  /// Bottom padding of a list with a floating action button over its end,
  /// so the last row can scroll clear of it: the extended button's height
  /// (56) plus its margin (16) and a little air.
  static const double fabClearance = 88;
}
