import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/moods/quick_mood_performer/quick_mood_performer_cubit.dart';
import 'package:orbit/di/locator.dart';
import 'package:orbit/presentation/moods/quick_mood_sheet.dart';
import 'package:orbit/presentation/reminders/reminder_suggestion_dialog.dart';
import 'package:orbit_core/orbit_core.dart';

/// Mood reminders in the app (vault: D047): a tapped reminder asks for a
/// number on Today, and after a few moods Orbit suggests turning them
/// on, once; coming back to Orbit plans again. Sits inside the tabs, so it
/// can switch to Today.
class RemindersHost extends StatefulWidget {
  const RemindersHost({required this.child, super.key});

  final Widget child;

  @override
  State<RemindersHost> createState() => _RemindersHostState();
}

/// Stateful for the subscriptions and the mood count.
class _RemindersHostState extends State<RemindersHost> {
  final _notifications = Locator.reminderNotifications;
  StreamSubscription<void>? _taps;
  StreamSubscription<Result<List<MoodEntry>>>? _moods;
  AppLifecycleListener? _lifecycle;
  int? _moodCount;
  bool _asking = false;

  /// Today is the first tab.
  static const int _todayTab = 0;

  @override
  void initState() {
    super.initState();
    if (!_notifications.isSupported) return;
    _taps = _notifications.taps.listen((_) => unawaited(_askForMood()));
    // Back in Orbit: the week ahead moves on a day, and the phone may be
    // in another time zone.
    _lifecycle = AppLifecycleListener(
      onResume: () => unawaited(Locator.reminderScheduler.replan()),
    );
    unawaited(_openIfLaunchedByTap());
    _moods = Locator.moods.watchAll().listen((result) {
      final count = result.toNullable()?.length;
      if (count == null) return;
      final previous = _moodCount;
      _moodCount = count;
      // The first count is the opening check; after it, only a new mood.
      if (previous == null || count > previous) _suggestIfDue();
    });
  }

  Future<void> _openIfLaunchedByTap() async {
    if (await _notifications.openedByTap()) await _askForMood();
  }

  /// One tap on a number saves it; Today then says so, with Undo and Add
  /// details (vault: D052).
  Future<void> _askForMood() async {
    if (!mounted) return;
    AutoTabsRouter.of(context).setActiveIndex(_todayTab);
    final quick = context.read<QuickMoodPerformerCubit>();
    final score = await showQuickMoodSheet(context);
    if (score == null || !mounted) return;
    // A reminder always asks for a new mood, even right after another.
    quick.forget();
    await quick.pick(score);
  }

  void _suggestIfDue() {
    if (_asking) return;
    _asking = true;
    unawaited(
      Locator.promptQueue.add(_askIfDue).whenComplete(() => _asking = false),
    );
  }

  Future<void> _askIfDue() async {
    final nudges = Locator.reminderNudges;
    if (!await nudges.shouldSuggest(moodCount: _moodCount ?? 0)) return;
    if (!mounted) return;
    if (await showReminderSuggestionDialog(context)) {
      await nudges.accept();
    } else {
      await nudges.decline();
    }
  }

  @override
  void dispose() {
    unawaited(_taps?.cancel());
    unawaited(_moods?.cancel());
    _lifecycle?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
