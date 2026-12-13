import 'dart:developer';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:orbit/application/interactions/interaction_form_holder/interaction_form_holder_cubit.dart';
import 'package:orbit_core/orbit_core.dart';

part 'interaction_performer_cubit.freezed.dart';
part 'interaction_performer_state.dart';

/// Saves and deletes interactions.
@injectable
class InteractionPerformerCubit extends Cubit<InteractionPerformerState> {
  InteractionPerformerCubit(this._interactions)
    : super(const InteractionPerformerState.initial());

  final IInteractionRepository _interactions;

  /// Creates or updates the interaction in [form], with its mood after, in
  /// one go.
  Future<void> save(InteractionFormHolderState form) async {
    final input = form.toInput();
    if (input == null || state is _InProgress) return;
    emit(const InteractionPerformerState.inProgress());
    final editingId = form.editingId;
    final result = editingId == null
        ? await _interactions.create(input)
        : await _interactions.update(editingId, input);
    if (isClosed) return;
    result.match((failure) {
      log('InteractionPerformerCubit.save: ${failure.message}');
      emit(
        const InteractionPerformerState.failure(
          message: 'Couldn’t save. Please try again.',
        ),
      );
    }, (saved) => emit(InteractionPerformerState.saved(interaction: saved)));
  }

  /// Deletes the interaction; its mood after stays, unlinked.
  Future<void> delete(String id) async {
    if (state is _InProgress) return;
    emit(const InteractionPerformerState.inProgress());
    final result = await _interactions.delete(id);
    if (isClosed) return;
    result.match((failure) {
      log('InteractionPerformerCubit.delete: ${failure.message}');
      emit(
        const InteractionPerformerState.failure(
          message: 'Couldn’t delete. Please try again.',
        ),
      );
    }, (_) => emit(const InteractionPerformerState.deleted()));
  }
}
