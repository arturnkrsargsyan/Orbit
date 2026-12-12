import 'package:auto_route/auto_route.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/moods/day_moods_watcher/day_moods_watcher_cubit.dart';
import 'package:orbit/di/locator.dart';
import 'package:orbit/presentation/moods/mood_sheet.dart';
import 'package:orbit/presentation/today/widgets/day_page.dart';
import 'package:orbit/presentation/today/widgets/today_header.dart';
import 'package:orbit_core/orbit_core.dart';

/// The home screen: log a mood and see how the day moved. Shows today by
/// default; arrows, a swipe or the date open other days.
@RoutePage()
class TodayScreen extends StatelessWidget implements AutoRouteWrapper {
  const TodayScreen({super.key});

  @override
  Widget wrappedRoute(BuildContext context) => BlocProvider(
    create: (_) => Locator.dayMoodsWatcherCubit..start(),
    child: this,
  );

  @override
  Widget build(BuildContext context) => const _TodayView();
}

/// Stateful for what only the screen cares about: which way the last day
/// change went (for the slide), the row to highlight after saving, the row
/// keys for scrolling to it, and the app-resume listener.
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

  DayMoodsWatcherCubit get _cubit => context.read<DayMoodsWatcherCubit>();

  @override
  void initState() {
    super.initState();
    // Coming back after midnight should show the new today, not yesterday.
    _lifecycle = AppLifecycleListener(onResume: () => _cubit.refreshToday());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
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

  Future<void> _pickDay(DayMoodsWatcherState state) async {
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

  void _handle(MoodSheetResult? result) {
    if (!mounted) return;
    switch (result) {
      case MoodSaved(:final entry):
        // A mood moved to another day takes the screen with it.
        _showDay(entry.moment.date);
        setState(() => _highlightId = entry.id);
        _scrollToHighlight();
      case MoodDeleted():
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(const SnackBar(content: Text('Mood deleted')));
      case null:
        break;
    }
  }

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
    return BlocConsumer<DayMoodsWatcherCubit, DayMoodsWatcherState>(
      // A saved mood reaches the list a moment after the sheet closes; scroll
      // to it once it is there.
      listenWhen: (previous, current) => previous.moods != current.moods,
      listener: (context, state) {
        if (state.moods.any((m) => m.id == _highlightId)) {
          _scrollToHighlight();
        }
      },
      builder: (context, state) => Scaffold(
        appBar: TodayHeader(
          day: state.day,
          today: state.today,
          onPickDay: () => _pickDay(state),
          onPreviousDay: () => _go(-1),
          onNextDay: () => _go(1),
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
              onPicked: (score) => _openNew(score, state.day),
              onTapMood: _openEdit,
              onBackToToday: () => _showDay(state.today),
              onRetry: _cubit.retry,
            ),
          ),
        ),
      ),
    );
  }
}
