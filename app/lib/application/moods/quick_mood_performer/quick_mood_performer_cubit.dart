import 'dart:async';
import 'dart:developer';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:orbit_core/orbit_core.dart';

part 'quick_mood_performer_cubit.freezed.dart';
part 'quick_mood_performer_state.dart';

/// Saves a mood with one tap, at the time of the tap (vault: D052). For
/// [correctFor] after it, another number changes that mood instead of
/// adding a second one, and [undo] takes it back.
@injectable
class QuickMoodPerformerCubit extends Cubit<QuickMoodPerformerState> {
  QuickMoodPerformerCubit(this._moods, this._clock)
    : super(const QuickMoodPerformerState());

  final IMoodRepository _moods;
  final Clock _clock;

  /// Long enough to notice a slip, short enough that a tap later on is
  /// clearly a new mood.
  static const Duration correctFor = Duration(minutes: 1);

  /// Taps wait for each other: two quick ones must end up as one mood.
  Future<void> _queue = Future.value();
  StreamSubscription<Result<MoodEntry>>? _entry;
  Timer? _timer;
  DateTime? _correctUntil;

  Future<void> pick(Score score) => _queue = _queue.then((_) => _pick(score));

  Future<void> undo() => _queue = _queue.then((_) => _undo());

  /// Leaves the last mood as it is: the next tap is a new one.
  void forget() {
    _stopFollowing();
    if (!isClosed) emit(const QuickMoodPerformerState());
  }

  Future<void> _pick(Score score) async {
    if (isClosed) return;
    final current = _correctable;
    if (current?.score == score) return;
    emit(state.copyWith(failure: null));
    final result = current == null
        ? await _moods.create(
            MoodInput(moment: LocalMoment.now(_clock), score: score),
          )
        : await _moods.update(
            current.id,
            // Details added in the meantime stay.
            MoodInput(
              moment: current.moment,
              score: score,
              note: current.note,
              tagIds: {for (final tag in current.tags) tag.id},
            ),
          );
    if (isClosed) return;
    result.match(
      (failure) => _fail('Couldn’t save this mood. Please try again.', failure),
      _follow,
    );
  }

  Future<void> _undo() async {
    final entry = state.saved;
    if (isClosed || entry == null) return;
    emit(state.copyWith(failure: null));
    final result = await _moods.delete(entry.id);
    if (isClosed) return;
    result.match(
      (failure) => _fail('Couldn’t undo. Please try again.', failure),
      (_) => forget(),
    );
  }

  /// The mood another number would change. Checked against the clock too:
  /// timers stand still while the phone sleeps.
  MoodEntry? get _correctable {
    final until = _correctUntil;
    if (until == null || _clock.nowUtc().isAfter(until)) return null;
    return state.saved;
  }

  /// Keeps up with [entry] while it can be corrected: it may get details,
  /// or be deleted or linked to an interaction, elsewhere on the screen.
  void _follow(MoodEntry entry) {
    _stopFollowing();
    emit(QuickMoodPerformerState(saved: entry));
    _correctUntil = _clock.nowUtc().add(correctFor);
    _timer = Timer(correctFor, forget);
    _entry = _moods
        .watch(entry.id)
        .listen(
          (result) => result.match((_) => forget(), (latest) {
            // Now an interaction's mood after: a stray tap here must not
            // change or delete that.
            if (latest.interactionId != null) {
              forget();
            } else if (!isClosed) {
              emit(state.copyWith(saved: latest));
            }
          }),
        );
  }

  void _stopFollowing() {
    _timer?.cancel();
    _timer = null;
    _correctUntil = null;
    unawaited(_entry?.cancel());
    _entry = null;
  }

  void _fail(String message, Failure failure) {
    log('QuickMoodPerformerCubit: ${failure.message}');
    emit(state.copyWith(failure: message));
  }

  @override
  Future<void> close() {
    _stopFollowing();
    return super.close();
  }
}
