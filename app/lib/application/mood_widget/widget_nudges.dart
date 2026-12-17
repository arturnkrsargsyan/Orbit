import 'package:injectable/injectable.dart';
import 'package:orbit/application/mood_widget/mood_widget.dart';
import 'package:orbit/application/mood_widget/widget_setup.dart';
import 'package:orbit_core/orbit_core.dart';

/// What Orbit should bring up about the widget, if anything.
enum WidgetNudge {
  /// "Log your mood from the home screen": once.
  suggestWidget,

  /// The widget is placed, but Xiaomi will block its taps.
  allowAutostart,
}

/// Decides when to bring up the widget (vault: D043) and remembers the
/// answers, so each thing is said only when it should be.
@injectable
class WidgetNudges {
  WidgetNudges(this._settings, this._widget, this._setup, this._clock);

  final ISettingsRepository _settings;
  final MoodWidget _widget;
  final WidgetSetup _setup;
  final Clock _clock;

  /// Moods logged before the widget is suggested: by then Orbit is a habit.
  static const int suggestAfterMoods = 3;

  /// How long "Not now" keeps the Autostart reminder quiet.
  static const Duration autostartQuiet = Duration(days: 7);

  /// What to bring up now, if anything; [moodCount] is how many moods
  /// there are, which the caller follows anyway.
  Future<WidgetNudge?> next({required int moodCount}) async {
    if (!_widget.isSupported) return null;
    // Unreadable answers: better quiet than asking again and again.
    final prompts = (await _settings.getWidgetPrompts()).toNullable();
    if (prompts == null) return null;
    final onHomeScreen = await _setup.isOnHomeScreen();
    if (onHomeScreen && await _needsAutostart(prompts)) {
      final quietUntil = prompts.autostartQuietUntil;
      if (quietUntil == null || !_clock.nowUtc().isBefore(quietUntil)) {
        return WidgetNudge.allowAutostart;
      }
      return null;
    }
    if (prompts.suggested || onHomeScreen) return null;
    return moodCount >= suggestAfterMoods ? WidgetNudge.suggestWidget : null;
  }

  /// Whether widget taps may be lost and nobody said they allowed it.
  Future<bool> needsAutostart() async {
    final prompts = (await _settings.getWidgetPrompts()).toNullable();
    return prompts != null && await _needsAutostart(prompts);
  }

  Future<bool> _needsAutostart(WidgetPrompts prompts) async =>
      switch (await _setup.autostart()) {
        AutostartState.blocked => true,
        AutostartState.unknown => !prompts.autostartConfirmed,
        AutostartState.notNeeded || AutostartState.allowed => false,
      };

  Future<void> markSuggested() => _change((p) => p.copyWith(suggested: true));

  Future<void> quietAutostart() => _change(
    (p) => p.copyWith(autostartQuietUntil: _clock.nowUtc().add(autostartQuiet)),
  );

  /// "I've allowed it": for phones where the switch can't be read.
  Future<void> confirmAutostart() =>
      _change((p) => p.copyWith(autostartConfirmed: true));

  Future<void> _change(WidgetPrompts Function(WidgetPrompts) change) async {
    final prompts = (await _settings.getWidgetPrompts()).toNullable();
    if (prompts == null) return;
    await _settings.setWidgetPrompts(change(prompts));
  }
}
