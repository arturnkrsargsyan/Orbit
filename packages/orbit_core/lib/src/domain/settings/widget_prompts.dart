import 'package:freezed_annotation/freezed_annotation.dart';

part 'widget_prompts.freezed.dart';

/// What Orbit has already said about the home-screen widget (vault: D043),
/// so it says each thing only when it should.
@freezed
abstract class WidgetPrompts with _$WidgetPrompts {
  const factory WidgetPrompts({
    /// The one-time "add the widget" suggestion was answered.
    @Default(false) bool suggested,

    /// "Not now" on the Autostart reminder: quiet until then (UTC).
    DateTime? autostartQuietUntil,

    /// "I've allowed it", for phones where Orbit can't read the switch.
    @Default(false) bool autostartConfirmed,
  }) = _WidgetPrompts;
}
