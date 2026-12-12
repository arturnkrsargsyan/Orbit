import 'dart:developer';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:orbit/application/moods/mood_form_holder/mood_form_holder_cubit.dart';
import 'package:orbit_core/orbit_core.dart';

part 'mood_performer_cubit.freezed.dart';
part 'mood_performer_state.dart';

/// Saves and deletes moods.
@injectable
class MoodPerformerCubit extends Cubit<MoodPerformerState> {
  MoodPerformerCubit(this._moods) : super(const MoodPerformerState.initial());

  final IMoodRepository _moods;

  /// Creates or updates the mood in [form].
  Future<void> save(MoodFormHolderState form) async {
    final input = form.toInput();
    if (input == null || state is _InProgress) return;
    emit(const MoodPerformerState.inProgress());
    final editingId = form.editingId;
    final result = editingId == null
        ? await _moods.create(input)
        : await _moods.update(editingId, input);
    if (isClosed) return;
    result.match((failure) {
      log('MoodPerformerCubit.save: ${failure.message}');
      emit(
        const MoodPerformerState.failure(
          message: 'Couldn’t save this mood. Please try again.',
        ),
      );
    }, (entry) => emit(MoodPerformerState.saved(entry: entry)));
  }

  Future<void> delete(String id) async {
    if (state is _InProgress) return;
    emit(const MoodPerformerState.inProgress());
    final result = await _moods.delete(id);
    if (isClosed) return;
    result.match((failure) {
      log('MoodPerformerCubit.delete: ${failure.message}');
      emit(
        const MoodPerformerState.failure(
          message: 'Couldn’t delete this mood. Please try again.',
        ),
      );
    }, (_) => emit(const MoodPerformerState.deleted()));
  }
}
