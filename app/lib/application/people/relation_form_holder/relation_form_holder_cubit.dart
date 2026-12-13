import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:orbit_core/orbit_core.dart';

part 'relation_form_holder_cubit.freezed.dart';
part 'relation_form_holder_state.dart';

/// Holds the connection sentence being written on someone's profile:
/// "[from] is [to]'s [label]", where one side is always that person (vault:
/// D005 Relations as sentences).
@injectable
class RelationFormHolderCubit extends Cubit<RelationFormHolderState> {
  RelationFormHolderCubit(this._people)
    : super(const RelationFormHolderState(personId: ''));

  final IPersonRepository _people;

  /// A note is a line or two of context, not a story.
  static const int noteMaxLength = 300;

  /// Someone added from the picker starts in the middle; their page can say
  /// more later.
  static final Score _newPersonCloseness = Score(5);

  /// A new connection on [personId]'s profile; they start as the sentence's
  /// subject ("Ani is …").
  void startNew(String personId) =>
      emit(RelationFormHolderState(personId: personId));

  void startEdit(Relation relation, {required String personId}) {
    final isSubject = relation.fromPersonId == personId;
    emit(
      RelationFormHolderState(
        personId: personId,
        editingId: relation.id,
        otherId: isSubject ? relation.toPersonId : relation.fromPersonId,
        personIsSubject: isSubject,
        label: relation.label.label,
        note: relation.note ?? '',
      ),
    );
  }

  void pickOther(String otherId) => emit(state.copyWith(otherId: otherId));

  /// "Ani is Ben's boss" ⇄ "Ben is Ani's boss".
  void swap() => emit(state.copyWith(personIsSubject: !state.personIsSubject));

  void setLabel(String label) => emit(state.copyWith(label: label));

  void setNote(String note) => emit(
    state.copyWith(
      note: note.length > noteMaxLength
          ? note.substring(0, noteMaxLength)
          : note,
    ),
  );

  /// Adds someone new with just [name] as the other person. Returns false
  /// if they couldn't be saved.
  Future<bool> addPerson(String name) async {
    final result = await _people.create(
      PersonInput(name: name, closeness: _newPersonCloseness),
    );
    return result.match((_) => false, (person) {
      if (!isClosed) emit(state.copyWith(otherId: person.id));
      return true;
    });
  }
}
