import 'dart:async';
import 'dart:developer';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:orbit_core/orbit_core.dart';

part 'day_moods_watcher_cubit.freezed.dart';
part 'day_moods_watcher_state.dart';

/// Watches the moods of one local day for Today.
///
/// Follows the calendar: at local midnight, or when [refreshToday] notices
/// the date changed (app resumed, travel), a screen showing today moves on
/// to the new today. Days after today can't be shown.
@injectable
class DayMoodsWatcherCubit extends Cubit<DayMoodsWatcherState> {
  DayMoodsWatcherCubit(this._moods, this._clock)
    : super(
        DayMoodsWatcherState(
          day: LocalMoment.now(_clock).date,
          today: LocalMoment.now(_clock).date,
        ),
      );

  final IMoodRepository _moods;
  final Clock _clock;

  StreamSubscription<Result<List<MoodEntry>>>? _daySubscription;
  StreamSubscription<Result<bool>>? _hasAnySubscription;
  Timer? _midnightTimer;

  LocalDate get _today => LocalMoment.now(_clock).date;

  /// Starts watching today.
  void start() {
    _hasAnySubscription ??= _moods.watchHasAny().listen(
      (result) => result.match(
        (failure) => log('DayMoodsWatcherCubit hasAny: ${failure.message}'),
        (hasAny) {
          if (!isClosed) emit(state.copyWith(hasAnyMood: hasAny));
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
        status: DayMoodsStatus.inProgress,
        moods: const [],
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
    unawaited(_daySubscription?.cancel());
    _daySubscription = _moods.watchDays(day, day).listen((result) {
      if (isClosed || state.day != day) return;
      result.match(
        (failure) {
          log('DayMoodsWatcherCubit: ${failure.message}');
          emit(state.copyWith(status: DayMoodsStatus.failure));
        },
        (moods) =>
            emit(state.copyWith(status: DayMoodsStatus.success, moods: moods)),
      );
    });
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
    await _daySubscription?.cancel();
    await _hasAnySubscription?.cancel();
    return super.close();
  }
}
