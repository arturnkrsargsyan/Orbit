import 'package:auto_route/auto_route.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/moods/quick_mood_performer/quick_mood_performer_cubit.dart';
import 'package:orbit/application/today/day_watcher/day_watcher_cubit.dart';
import 'package:orbit/di/locator.dart';
import 'package:orbit/presentation/core/router/app_router.gr.dart';
import 'package:orbit/presentation/core/ui/widgets/page_shortcuts.dart';
import 'package:orbit/presentation/interactions/interaction_form_result.dart';
import 'package:orbit/presentation/moods/mood_sheet.dart';
import 'package:orbit/presentation/today/widgets/day_page.dart';
import 'package:orbit/presentation/today/widgets/today_header.dart';
import 'package:orbit_core/orbit_core.dart';

/// The home screen: log a mood or an interaction and see how the day
/// moved. Shows today by default; arrows, a swipe or the date open other
/// days.
@RoutePage()
class TodayScreen extends StatelessWidget implements AutoRouteWrapper {
  const TodayScreen({super.key});

  @override
  Widget wrappedRoute(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider(create: (_) => Locator.dayWatcherCubit..start()),
      BlocProvider(create: (_) => Locator.openPlansWatcherCubit..start()),
      BlocProvider(create: (_) => Locator.backupStatusWatcherCubit..start()),
    ],
    child: this,
  );

  @override
  Widget build(BuildContext context) => const _TodayView();
}

/// Stateful for what only the screen cares about: which way the last day
/// change went (for the slide), the row to highlight after saving, the row
/// keys for scrolling to it, and the listeners for the app coming back and
/// for leaving Today.
class _TodayView extends StatefulWidget {
  const _TodayView();

  @override
  State<_TodayView> createState() => _TodayViewState();
}

class _TodayViewState extends State<_TodayView> {
  /// A sideways fling faster than this (logical pixels per second) changes
  /// the day; slower drags are ignored, so scrolling the list vertically with
  /// a slightly diagonal thumb doesn't flip days by accident.
  static const double _swipeVelocity = 400;

  /// How far a page slides while changing days, as a share of the screen
  /// width. Small on purpose: a hint of direction, mostly a fade.
  static const double _slideShare = 0.12;

  static const _dayChangeDuration = Duration(milliseconds: 280);

  late final AppLifecycleListener _lifecycle;
  final _rowKeys = <String, GlobalKey>{};
  String? _highlightId;

  /// Which way the last day change went: -1 back in time, 1 forward.
  int _direction = 0;

  late final RootStackRouter _router = context.router.root;

  /// Every way out of Today: the router itself reports pages opening over
  /// it, its history the tab changes.
  late final Listenable _navigation = Listenable.merge([
    _router,
    _router.navigationHistory,
  ]);
  late final QuickMoodPerformerCubit _quickMood = context.read();

  DayWatcherCubit get _cubit => context.read<DayWatcherCubit>();

  @override
  void initState() {
    super.initState();
    // Coming back after midnight should show the new today, not yesterday.
    _lifecycle = AppLifecycleListener(onResume: () => _cubit.refreshToday());
    _navigation.addListener(_forgetQuickMoodElsewhere);
  }

  @override
  void dispose() {
    _navigation.removeListener(_forgetQuickMoodElsewhere);
    _lifecycle.dispose();
    super.dispose();
  }

  /// Once Today is left, the last quick mood is settled: coming back, a tap
  /// means a new one (vault: D052).
  void _forgetQuickMoodElsewhere() {
    if (_router.topRoute.name != TodayRoute.name) _quickMood.forget();
  }

  void _onQuickMood(BuildContext context, QuickMoodPerformerState state) {
    if (state.failure case final message?) _say(message);
    // Answered from a reminder while a past day was open.
    if (state.saved != null) _showDay(_cubit.state.today);
  }

  void _go(int direction) {
    setState(() => _direction = direction);
    direction < 0 ? _cubit.previousDay() : _cubit.nextDay();
  }

  void _showDay(LocalDate day) {
    final current = _cubit.state.day;
    if (day == current) return;
    setState(() => _direction = day.isBefore(current) ? -1 : 1);
    _cubit.showDay(day);
  }

  Future<void> _pickDay(DayWatcherState state) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(state.day.year, state.day.month, state.day.day),
      firstDate: DateTime(2000),
      lastDate: DateTime(state.today.year, state.today.month, state.today.day),
      helpText: 'Go to a day',
    );
    if (picked != null && mounted) {
      _showDay(LocalDate(picked.year, picked.month, picked.day));
    }
  }

  Future<void> _openNew(Score score, LocalDate day) async =>
      _handle(await showMoodSheet(context, score: score, day: day));

  Future<void> _openEdit(MoodEntry entry) async =>
      _handle(await showMoodSheet(context, entry: entry));

  /// On a past day the new interaction starts on that day.
  Future<void> _logInteraction(LocalDate day) async => _handleInteraction(
    await context.router.push<InteractionFormResult>(
      InteractionFormRoute(day: day),
    ),
  );

  Future<void> _openInteraction(Interaction interaction) async =>
      _handleInteraction(
        await context.router.push<InteractionFormResult>(
          InteractionFormRoute(interaction: interaction),
        ),
      );

  void _handle(MoodSheetResult? result) {
    if (!mounted) return;
    switch (result) {
      case MoodSaved(:final entry):
        _highlight(entry.id, entry.moment.date);
      case MoodDeleted():
        _say('Mood deleted');
      case null:
        break;
    }
  }

  void _handleInteraction(InteractionFormResult? result) {
    if (!mounted) return;
    switch (result) {
      case InteractionSaved(:final interaction):
        _highlight(interaction.id, interaction.moment.date);
      case InteractionDeleted():
        _say('Interaction deleted');
      case null:
        break;
    }
  }

  /// Shows the day of a just-saved entry (it may have moved to another
  /// day) and makes its row glow.
  void _highlight(String id, LocalDate day) {
    _showDay(day);
    setState(() => _highlightId = id);
    _scrollToHighlight();
  }

  void _say(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));

  /// After the frame, so the saved row exists (it may be on a day that has
  /// just been switched to) before scrolling it to the middle.
  void _scrollToHighlight() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final rowContext = _rowKeys[_highlightId]?.currentContext;
      if (rowContext == null || !rowContext.mounted) return;
      Scrollable.ensureVisible(
        rowContext,
        alignment: 0.5,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        // A saved entry reaches the list a moment after the form closes;
        // scroll to it once it is there.
        BlocListener<DayWatcherCubit, DayWatcherState>(
          listenWhen: (previous, current) =>
              previous.moods != current.moods ||
              previous.interactions != current.interactions,
          listener: (context, state) {
            if (state.entries.any((e) => e.id == _highlightId)) {
              _scrollToHighlight();
            }
          },
        ),
        // Going to another day leaves today too.
        BlocListener<DayWatcherCubit, DayWatcherState>(
          listenWhen: (previous, current) =>
              previous.isToday && !current.isToday,
          listener: (context, state) => _quickMood.forget(),
        ),
        BlocListener<QuickMoodPerformerCubit, QuickMoodPerformerState>(
          listenWhen: (previous, current) =>
              (current.failure != null &&
                  previous.failure != current.failure) ||
              (previous.saved == null && current.saved != null),
          listener: _onQuickMood,
        ),
      ],
      child: BlocBuilder<DayWatcherCubit, DayWatcherState>(
        builder: (context, state) => PageShortcuts(
          // ← / → step through days, like the arrows in the header (D039).
          shortcuts: {
            const SingleActivator(LogicalKeyboardKey.arrowLeft): () => _go(-1),
            const SingleActivator(LogicalKeyboardKey.arrowRight): () {
              if (!state.isToday) _go(1);
            },
          },
          child: Scaffold(
            appBar: TodayHeader(
              day: state.day,
              today: state.today,
              onPickDay: () => _pickDay(state),
              onPreviousDay: () => _go(-1),
              onNextDay: () => _go(1),
            ),
            floatingActionButton: FloatingActionButton.extended(
              // No flight between pages: the tabs stay alive side by side, and
              // several buttons sharing the default hero tag would clash.
              heroTag: null,
              onPressed: () => _logInteraction(state.day),
              icon: const Icon(Icons.forum_outlined),
              label: const Text('Log interaction'),
            ),
            body: GestureDetector(
              // A sideways swipe moves between days.
              onHorizontalDragEnd: (details) {
                final velocity = details.primaryVelocity ?? 0;
                if (velocity > _swipeVelocity) {
                  _go(-1);
                } else if (velocity < -_swipeVelocity && !state.isToday) {
                  _go(1);
                }
              },
              child: AnimatedSwitcher(
                duration: _dayChangeDuration,
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                // Going back in time, the new day comes in from the left and the
                // old one leaves to the right; forward is the mirror image.
                transitionBuilder: (child, animation) {
                  final isIncoming = child.key == ValueKey(state.day);
                  final share = isIncoming ? _slideShare : -_slideShare;
                  final from = Offset(share * _direction, 0);
                  return FadeTransition(
                    opacity: animation,
                    child: SlideTransition(
                      position: Tween(
                        begin: from,
                        end: Offset.zero,
                      ).animate(animation),
                      child: child,
                    ),
                  );
                },
                child: DayPage(
                  key: ValueKey(state.day),
                  state: state,
                  rowKeys: _rowKeys,
                  highlightedId: _highlightId,
                  onPickedPastDay: (score) => _openNew(score, state.day),
                  onTapMood: _openEdit,
                  onTapInteraction: _openInteraction,
                  onBackToToday: () => _showDay(state.today),
                  onRetry: _cubit.retry,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
