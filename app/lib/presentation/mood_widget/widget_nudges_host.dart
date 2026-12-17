import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/mood_widget/widget_nudges.dart';
import 'package:orbit/application/mood_widget/widget_setup.dart';
import 'package:orbit/di/locator.dart';
import 'package:orbit/presentation/mood_widget/autostart_dialog.dart';
import 'package:orbit/presentation/mood_widget/widget_suggestion_dialog.dart';
import 'package:orbit_core/orbit_core.dart';

/// Brings up the widget when it's time (vault: D043): on opening (once the
/// moods are counted), on coming back, and when a mood is logged. Questions wait their turn in the
/// [PromptQueue], so they never stack on the sync question.
class WidgetNudgesHost extends StatefulWidget {
  const WidgetNudgesHost({required this.child, super.key});

  final Widget child;

  @override
  State<WidgetNudgesHost> createState() => _WidgetNudgesHostState();
}

/// Stateful for the lifecycle listener, the mood count and not asking twice.
class _WidgetNudgesHostState extends State<WidgetNudgesHost> {
  final _nudges = Locator.widgetNudges;
  AppLifecycleListener? _lifecycle;
  StreamSubscription<Result<List<MoodEntry>>>? _moods;
  int? _moodCount;
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    if (!Locator.moodWidget.isSupported) return;
    _lifecycle = AppLifecycleListener(onResume: _check);
    // A new mood may be the one that makes the suggestion due.
    _moods = Locator.moods.watchAll().listen((result) {
      final count = result.toNullable()?.length;
      if (count == null) return;
      final previous = _moodCount;
      _moodCount = count;
      // The first count is the opening check; after it, only a new mood.
      if (previous == null || count > previous) _check();
    });
  }

  void _check() {
    if (_checking || _moodCount == null) return;
    _checking = true;
    unawaited(
      Locator.promptQueue.add(_askIfDue).whenComplete(() => _checking = false),
    );
  }

  Future<void> _askIfDue() async {
    final nudge = await _nudges.next(moodCount: _moodCount ?? 0);
    if (nudge == null || !mounted) return;
    switch (nudge) {
      case WidgetNudge.suggestWidget:
        await _suggest();
      case WidgetNudge.allowAutostart:
        await _askAutostart();
    }
  }

  Future<void> _suggest() async {
    final needsAutostart = await _nudges.needsAutostart();
    final canPin = await Locator.widgetSetup.canPin();
    if (!mounted) return;
    final add = await showWidgetSuggestionDialog(
      context,
      needsAutostart: needsAutostart,
      canPin: canPin,
    );
    await _nudges.markSuggested();
    if (!add) return;
    await Locator.widgetSetup.pin();
    // Xiaomi: straight on to the step without which taps are lost.
    if (needsAutostart && mounted) await _askAutostart();
  }

  Future<void> _askAutostart() async {
    final state = await Locator.widgetSetup.autostart();
    if (!mounted) return;
    final answer = await showAutostartDialog(
      context,
      canTell: state != AutostartState.unknown,
    );
    switch (answer) {
      case AutostartAnswer.allowed:
        await _nudges.confirmAutostart();
      case AutostartAnswer.open:
        // Quiet for a while either way: coming back from the page mustn't
        // ask again at once. Settings has the switch any time.
        await _nudges.quietAutostart();
        await Locator.widgetSetup.openAutostart();
      case AutostartAnswer.notNow:
        await _nudges.quietAutostart();
    }
  }

  @override
  void dispose() {
    _lifecycle?.dispose();
    unawaited(_moods?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
