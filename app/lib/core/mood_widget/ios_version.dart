/// The first iOS with interactive widgets, which the mood widget needs
/// (vault: D044).
const int firstInteractiveWidgetIos = 17;

/// The major iOS version in `Platform.operatingSystemVersion`, such as 17 in
/// "Version 17.4 (Build 21E213)" or "17.4.1"; null if there is none.
int? iosMajorVersion(String operatingSystemVersion) {
  final match = RegExp(r'\d+').firstMatch(operatingSystemVersion);
  return match == null ? null : int.tryParse(match.group(0)!);
}
