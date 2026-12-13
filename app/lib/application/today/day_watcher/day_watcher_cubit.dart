import 'dart:async';
import 'dart:developer';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:orbit_core/orbit_core.dart';

part 'day_watcher_cubit.freezed.dart';
part 'day_watcher_state.dart';

/// Watches one local day for Today: its moods, its interactions and the
/// people in them.
///
/// Follows the calendar: at local midnight, or when [refreshToday] notices
/// the date changed (app resumed, travel), a screen showing today moves on
/// to the new today. Days after today can't be shown.
@injectable
class DayWatcherCubit extends Cubit<DayWatcherState> {
  DayWatcherCubit(this._moods, this._interactions, this._people, this._clock)
    : super(
        DayWatcherState(
          day: LocalMoment.now(_clock).date,
          today: LocalMoment.now(_clock).date,
        ),
      );

  final IMoodRepository _moods;
  final IInteractionRepository _interactions;
  final IPersonRepository _people;
  final Clock _clock;

  StreamSubscription<Result<List<MoodEntry>>>? _moodsSubscription;
  StreamSubscription<Result<List<Interaction>>>? _interactionsSubscription;
  StreamSubscription<Result<List<Person>>>? _peopleSubscription;
  StreamSubscription<Result<bool>>? _hasAnySubscription;

  /// What has arrived for the day being watched: it shows once both have,
  /// so moods and interactions don't pop in one after the other.
  bool _moodsLoaded = false;
  bool _interactionsLoaded = false;

  /// Set when either half failed, so the other half arriving later
  /// doesn't hide the failure.
  bool _failed = false;
  Timer? _midnightTimer;

  LocalDate get _today => LocalMoment.now(_clock).date;

  /// Starts watching today.
  void start() {
    _hasAnySubscription ??= _moods.watchHasAny().listen(
      (result) => result.match(
        (failure) => log('DayWatcherCubit hasAny: ${failure.message}'),
        (hasAny) {
          if (!isClosed) emit(state.copyWith(hasAnyMood: hasAny));
        },
      ),
    );
    _peopleSubscription ??= _people
        .watchAll(includeArchived: true)
        .listen(
          (result) => result.match(
            (failure) => log('DayWatcherCubit people: ${failure.message}'),
            (people) {
              if (!isClosed) {
                emit(state.copyWith(people: {for (final p in people) p.id: p}));
              }
            },
          ),
        );
    _scheduleMidnight();
    _watch(state.day);
  }

  /// Shows [day]; a future day becomes today.
  void showDay(LocalDate day) {
    final today = _today;
    final target = day.isAfter(today) ? today : day;
    if (target == state.day && today == state.today) return;
    emit(
      state.copyWith(
        day: target,
        today: today,
        status: DayStatus.inProgress,
        moods: const [],
        interactions: const [],
      ),
    );
    _watch(target);
  }

  void previousDay() => showDay(state.day.addDays(-1));

  void nextDay() => showDay(state.day.addDays(1));

  void showToday() => showDay(_today);

  /// Call when the app comes back to the foreground: the date may have
  /// changed while it was away.
  void refreshToday() {
    final today = _today;
    _scheduleMidnight();
    if (today == state.today) return;
    if (state.isToday) {
      showDay(today);
    } else {
      emit(state.copyWith(today: today));
    }
  }

  /// Watches [day] again, e.g. after a failure.
  void retry() => _watch(state.day);

  void _watch(LocalDate day) {
    unawaited(_moodsSubscription?.cancel());
    unawaited(_interactionsSubscription?.cancel());
    _moodsLoaded = false;
    _interactionsLoaded = false;
    _failed = false;
    _moodsSubscription = _moods.watchDays(day, day).listen((result) {
      if (isClosed || state.day != day) return;
      result.match(_fail, (moods) {
        _moodsLoaded = true;
        emit(state.copyWith(status: _loadedStatus, moods: moods));
      });
    });
    _interactionsSubscription = _interactions.watchDays(day, day).listen((
      result,
    ) {
      if (isClosed || state.day != day) return;
      result.match(_fail, (interactions) {
        _interactionsLoaded = true;
        emit(state.copyWith(status: _loadedStatus, interactions: interactions));
      });
    });
  }

  DayStatus get _loadedStatus => _failed
      ? DayStatus.failure
      : _moodsLoaded && _interactionsLoaded
      ? DayStatus.success
      : DayStatus.inProgress;

  void _fail(Failure failure) {
    log('DayWatcherCubit: ${failure.message}');
    _failed = true;
    emit(state.copyWith(status: DayStatus.failure));
  }

  void _scheduleMidnight() {
    _midnightTimer?.cancel();
    final wallNow = LocalMoment.now(_clock).wallTime;
    final nextMidnight = DateTime.utc(
      wallNow.year,
      wallNow.month,
      wallNow.day + 1,
    );
    // A second late, so "today" has surely changed when it fires.
    final wait = nextMidnight.difference(wallNow) + const Duration(seconds: 1);
    _midnightTimer = Timer(wait, refreshToday);
  }

  @override
  Future<void> close() async {
    _midnightTimer?.cancel();
    await _moodsSubscription?.cancel();
    await _interactionsSubscription?.cancel();
    await _peopleSubscription?.cancel();
    await _hasAnySubscription?.cancel();
    return super.close();
  }
}
