import 'dart:typed_data';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:orbit_core/orbit_core.dart';

part 'person_form_holder_cubit.freezed.dart';
part 'person_form_holder_state.dart';

/// Holds the person form while it is being filled in or edited.
@injectable
class PersonFormHolderCubit extends Cubit<PersonFormHolderState> {
  PersonFormHolderCubit(this._people, this._tags)
    : super(PersonFormHolderState(closeness: Score(_defaultCloseness)));

  /// The middle of the scale: a fair start until the user picks.
  static const int _defaultCloseness = 5;

  /// Room for "Anna from the climbing gym", short enough for one list row.
  static const int nameMaxLength = 80;

  /// The story of how you met: a few sentences.
  static const int howWeMetMaxLength = 800;

  /// Notes collect over the years, so they get more room than a mood note.
  static const int notesMaxLength = 2000;

  final IPersonRepository _people;
  final ITagRepository _tags;

  /// The form as it was opened, to tell whether anything changed.
  late PersonFormHolderState _baseline = state;

  /// Whether leaving now would lose edits ("Discard changes?").
  bool get hasChanges =>
      state.copyWith(otherNames: const {}) !=
      _baseline.copyWith(otherNames: const {});

  Future<void> startNew() => _start(state);

  Future<void> startEdit(Person person) => _start(
    PersonFormHolderState(
      editingId: person.id,
      name: person.name,
      closeness: person.closeness,
      desiredCloseness: person.desiredCloseness,
      tagIds: {for (final tag in person.tags) tag.id},
      birthday: DateDraft.of(person.birthday),
      metDate: DateDraft.of(person.metDate),
      howWeMet: person.howWeMet ?? '',
      notes: person.notes ?? '',
    ),
  );

  Future<void> _start(PersonFormHolderState form) async {
    _baseline = form;
    emit(form);
    // Names are only a hint: if they fail to load, the form works without.
    final result = await _people.watchAll(includeArchived: true).first;

    if (isClosed) return;
    result.match((_) {}, (people) {
      emit(
        state.copyWith(
          otherNames: {
            for (final person in people)
              if (person.id != form.editingId) person.name.toLowerCase(),
          },
        ),
      );
    });
  }

  void setName(String name) => emit(
    state.copyWith(
      name: name.length > nameMaxLength
          ? name.substring(0, nameMaxLength)
          : name,
    ),
  );

  /// Gives them this photo, once saved.
  void setPhoto(Uint8List jpeg) => emit(state.copyWith(photo: PhotoSet(jpeg)));

  /// Takes the photo off. One only chosen here, with none saved before
  /// ([isSaved]), leaves nothing to change.
  void removePhoto({required bool isSaved}) => emit(
    state.copyWith(
      photo: isSaved ? const PhotoRemoved() : const PhotoUnchanged(),
    ),
  );

  void setCloseness(Score closeness) =>
      emit(state.copyWith(closeness: closeness));

  /// Null clears it: desired closeness is optional.
  void setDesiredCloseness(Score? desired) =>
      emit(state.copyWith(desiredCloseness: desired));

  void toggleTag(String id) {
    final tagIds = {...state.tagIds};
    if (!tagIds.remove(id)) tagIds.add(id);
    emit(state.copyWith(tagIds: tagIds));
  }

  /// Finds or creates a tag of [kind] and selects it.
  Future<bool> addTag(TagKind kind, String label) async {
    if (TagLabel.normalise(label).isEmpty) return false;
    final result = await _tags.findOrCreate(kind, label);

    return result.match((_) => false, (tag) {
      if (!isClosed) emit(state.copyWith(tagIds: {...state.tagIds, tag.id}));
      return true;
    });
  }

  void setBirthday(DateDraft birthday) =>
      emit(state.copyWith(birthday: birthday));

  void setMetDate(DateDraft metDate) => emit(state.copyWith(metDate: metDate));

  void setHowWeMet(String text) =>
      emit(state.copyWith(howWeMet: _clamp(text, howWeMetMaxLength)));

  void setNotes(String text) =>
      emit(state.copyWith(notes: _clamp(text, notesMaxLength)));

  static String _clamp(String text, int max) =>
      text.length > max ? text.substring(0, max) : text;
}
