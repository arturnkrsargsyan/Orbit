import 'package:orbit_core/orbit_core.dart';

/// A number tapped on the home-screen widget, as Kotlin sends it
/// (vault: D043): `orbit://mood?score=7&at=<UTC milliseconds>`.
class MoodWidgetTap {
  const MoodWidgetTap({required this.score, required this.at});

  final Score score;

  /// When the number was tapped: the mood is logged for then, not for when
  /// the background process got round to it.
  final DateTime at;

  static const String scheme = 'orbit';
  static const String host = 'mood';

  /// Null for anything else, or a score outside 1–10.
  static MoodWidgetTap? tryParse(Uri? uri) {
    if (uri == null || uri.scheme != scheme || uri.host != host) return null;
    final score = int.tryParse(uri.queryParameters['score'] ?? '');
    final at = int.tryParse(uri.queryParameters['at'] ?? '');
    if (score == null || at == null) return null;
    return Score.validate(score).match(
      (_) => null,
      (score) => MoodWidgetTap(
        score: score,
        at: DateTime.fromMillisecondsSinceEpoch(at, isUtc: true),
      ),
    );
  }
}
