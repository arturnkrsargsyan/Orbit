import 'dart:developer';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:orbit/application/people/person_form_holder/person_form_holder_cubit.dart';
import 'package:orbit_core/orbit_core.dart';

part 'person_performer_cubit.freezed.dart';
part 'person_performer_state.dart';

/// Saves, archives and restores people. There is no delete (D034).
@injectable
class PersonPerformerCubit extends Cubit<PersonPerformerState> {
  PersonPerformerCubit(this._people)
    : super(const PersonPerformerState.initial());

  final IPersonRepository _people;

  /// Creates or updates the person in [form].
  Future<void> save(PersonFormHolderState form) async {
    final input = form.toInput();
    if (input == null || state is _InProgress) return;
    emit(const PersonPerformerState.inProgress());

    final editingId = form.editingId;
    final result = editingId == null
        ? await _people.create(input)
        : await _people.update(editingId, input);

    if (isClosed) return;
    result.match(
      (failure) => _fail('save', failure, 'Couldn’t save. Please try again.'),
      (person) => emit(PersonPerformerState.saved(person: person)),
    );
  }

  Future<void> archive(String id) async {
    if (state is _InProgress) return;
    emit(const PersonPerformerState.inProgress());

    final result = await _people.archive(id);

    if (isClosed) return;
    result.match(
      (failure) =>
          _fail('archive', failure, 'Couldn’t archive. Please try again.'),
      (_) => emit(const PersonPerformerState.archived()),
    );
  }

  Future<void> restore(String id) async {
    if (state is _InProgress) return;
    emit(const PersonPerformerState.inProgress());

    final result = await _people.restore(id);
    if (isClosed) return;

    result.match(
      (failure) =>
          _fail('restore', failure, 'Couldn’t restore. Please try again.'),
      (_) => emit(const PersonPerformerState.restored()),
    );
  }

  void _fail(String action, Failure failure, String message) {
    log('PersonPerformerCubit.$action: ${failure.message}');
    emit(PersonPerformerState.failure(message: message));
  }
}
