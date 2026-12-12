import 'dart:developer';
import 'dart:math' show Random;

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:orbit_core/orbit_core.dart';

part 'sample_data_performer_cubit.freezed.dart';
part 'sample_data_performer_state.dart';

/// Debug only: fills the app with realistic-looking data for trying screens
/// (vault: D018 Sample data without flavors). Settings shows it only in
/// debug builds. Later stages add people and interactions.
@injectable
class SampleDataPerformerCubit extends Cubit<SampleDataPerformerState> {
  SampleDataPerformerCubit(
    this._moods,
    this._tags,
    this._clock, {
    @ignoreParam Random? random,
  }) : _random = random ?? Random(),
       super(const SampleDataPerformerState.initial());

  final IMoodRepository _moods;
  final ITagRepository _tags;
  final Clock _clock;
  final Random _random;

  static const int days = 14;
  static const _tagLabels = [
    'tired',
    'calm',
    'anxious',
    'happy',
    'stressed',
    'focused',
    'grateful',
  ];
  static const _notes = [
    'Slow start',
    'Good walk outside',
    'Too much screen time',
    'Long day at work',
    'Nice dinner',
  ];

  /// Adds 2–5 moods a day for the last [days] days (today up to now).
  Future<void> addSampleMoods() async {
    if (state is _InProgress) return;
    emit(const SampleDataPerformerState.inProgress());

    final tagIds = <String>[];
    for (final label in _tagLabels) {
      (await _tags.findOrCreate(TagKind.mood, label)).match(
        (failure) => log('SampleData tag: ${failure.message}'),
        (tag) => tagIds.add(tag.id),
      );
    }

    final now = LocalMoment.now(_clock);
    var added = 0;
    for (var back = days - 1; back >= 0; back--) {
      final day = now.date.addDays(-back);
      // Each day drifts around its own baseline, like real days do.
      final baseline = 3 + _random.nextInt(5);
      final count = 2 + _random.nextInt(4);
      for (var i = 0; i < count; i++) {
        final minutes = 7 * 60 + _random.nextInt(16 * 60);
        final moment = LocalMoment.fromLocal(
          DateTime(day.year, day.month, day.day, minutes ~/ 60, minutes % 60),
          now.offset,
        );
        if (moment.utc.isAfter(now.utc)) continue;
        final score = (baseline + _random.nextInt(5) - 2).clamp(1, 10);
        final input = MoodInput(
          moment: moment,
          score: Score(score),
          note: _random.nextInt(4) == 0
              ? _notes[_random.nextInt(_notes.length)]
              : null,
          tagIds: {
            for (var t = _random.nextInt(3); t > 0 && tagIds.isNotEmpty; t--)
              tagIds[_random.nextInt(tagIds.length)],
          },
        );
        (await _moods.create(input)).match(
          (failure) => log('SampleData mood: ${failure.message}'),
          (_) => added++,
        );
      }
    }
    if (isClosed) return;
    emit(SampleDataPerformerState.success(moodsAdded: added));
  }
}
