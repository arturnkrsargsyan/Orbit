import 'dart:async';
import 'dart:developer';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:orbit_core/orbit_core.dart';

part 'mood_effect_watcher_cubit.freezed.dart';
part 'mood_effect_watcher_state.dart';

/// "Effect on you" for one person: your mood just before time with them
/// against just after, all time (vault: D014 Insight rules).
@injectable
class MoodEffectWatcherCubit extends Cubit<MoodEffectWatcherState> {
  MoodEffectWatcherCubit(this._interactions, this._moods)
    : super(const MoodEffectWatcherState.inProgress());

  final IInteractionRepository _interactions;
  final IMoodRepository _moods;
  StreamSubscription<Result<List<Interaction>>>? _subscription;
  StreamSubscription<Result<List<MoodEntry>>>? _moodsSubscription;
  List<Interaction> _latest = const [];

  /// The moods around [_latest], kept to recount when interactions change
  /// within the same days.
  List<MoodEntry>? _nearbyMoods;

  /// The days of moods being watched, so new interactions inside them
  /// don't restart the mood watch.
  (LocalDate, LocalDate)? _moodDays;

  void start(String personId) {
    if (_subscription != null) return;
    _subscription = _interactions.watchForPerson(personId).listen((result) {
      if (isClosed) return;
      result.match(_fail, (interactions) {
        _latest = interactions;
        if (interactions.isEmpty) {
          emit(
            MoodEffectWatcherState.success(MoodEffect.of(const [], const [])),
          );
          return;
        }
        _watchMoodsAround(interactions);
      });
    });
  }

  /// Moods from the day before the first interaction to the day after the
  /// last: the 6-hour window can cross midnight either way.
  void _watchMoodsAround(List<Interaction> interactions) {
    var first = interactions.first.moment.date;
    var last = first;
    for (final interaction in interactions) {
      final day = interaction.moment.date;
      if (day.isBefore(first)) first = day;
      if (day.isAfter(last)) last = day;
    }
    final days = (first.addDays(-1), last.addDays(1));
    final moods = _nearbyMoods;
    if (days == _moodDays) {
      // Same days: the moods already watched still apply; recount with the
      // new interactions.
      if (moods != null) {
        emit(MoodEffectWatcherState.success(MoodEffect.of(_latest, moods)));
      }
      return;
    }
    _moodDays = days;
    _nearbyMoods = null;
    unawaited(_moodsSubscription?.cancel());
    _moodsSubscription = _moods.watchDays(days.$1, days.$2).listen((result) {
      if (isClosed) return;
      result.match(_fail, (moods) {
        _nearbyMoods = moods;
        emit(MoodEffectWatcherState.success(MoodEffect.of(_latest, moods)));
      });
    });
  }

  void _fail(Failure failure) {
    log('MoodEffectWatcherCubit: ${failure.message}');
    emit(const MoodEffectWatcherState.failure());
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    await _moodsSubscription?.cancel();
    return super.close();
  }
}
