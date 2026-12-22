import 'dart:developer';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fpdart/fpdart.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:orbit/application/people/relation_form_holder/relation_form_holder_cubit.dart';
import 'package:orbit_core/orbit_core.dart';

part 'relation_performer_cubit.freezed.dart';
part 'relation_performer_state.dart';

/// Saves and deletes connections. The label is a relation tag, found or
/// created on save, so the same words are reused (and renaming the tag
/// later fixes a typo everywhere).
@injectable
class RelationPerformerCubit extends Cubit<RelationPerformerState> {
  RelationPerformerCubit(this._relations, this._tags)
    : super(const RelationPerformerState.initial());

  final IRelationRepository _relations;
  final ITagRepository _tags;

  Future<void> save(RelationFormHolderState form) async {
    final from = form.fromPersonId;
    final to = form.toPersonId;
    if (!form.canSave || from == null || to == null) return;
    if (state is _InProgress) return;
    emit(const RelationPerformerState.inProgress());

    final label = await _tags.findOrCreate(TagKind.relation, form.label);
    final result = await label.match(
      (failure) async => Left<Failure, Relation>(failure),
      (tag) {
        final input = RelationInput(
          fromPersonId: from,
          toPersonId: to,
          labelTagId: tag.id,
          note: form.note.trim().isEmpty ? null : form.note.trim(),
        );
        final editingId = form.editingId;
        return editingId == null
            ? _relations.create(input)
            : _relations.update(editingId, input);
      },
    );
    if (isClosed) return;
    result.match((failure) {
      log('RelationPerformerCubit.save: ${failure.message}');
      emit(
        RelationPerformerState.failure(
          message: failure is DuplicateRelationFailure
              ? 'They’re already connected this way'
              : 'Couldn’t save. Please try again.',
        ),
      );
    }, (relation) => emit(RelationPerformerState.saved(relation: relation)));
  }

  Future<void> delete(String id) async {
    if (state is _InProgress) return;
    emit(const RelationPerformerState.inProgress());
    final result = await _relations.delete(id);
    if (isClosed) return;
    result.match((failure) {
      log('RelationPerformerCubit.delete: ${failure.message}');
      emit(
        const RelationPerformerState.failure(
          message: 'Couldn’t delete. Please try again.',
        ),
      );
    }, (_) => emit(const RelationPerformerState.deleted()));
  }
}
