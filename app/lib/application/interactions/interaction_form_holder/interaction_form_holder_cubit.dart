import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:orbit/application/core/start_moment.dart';
import 'package:orbit_core/orbit_core.dart';

part 'interaction_form_holder_cubit.freezed.dart';
part 'interaction_form_holder_state.dart';

/// Holds what the "Log interaction" form edits. Only "who" is required
/// (vault: Log an interaction).
@injectable
class InteractionFormHolderCubit extends Cubit<InteractionFormHolderState> {
  InteractionFormHolderCubit(this._people, this._tags, this._clock)
    : super(InteractionFormHolderState(moment: LocalMoment.now(_clock)));

  final IPersonRepository _people;
  final ITagRepository _tags;
  final Clock _clock;

  /// Room for a few honest sentences, the same as a mood note.
  static const int textMaxLength = 800;

  /// A person added from the picker starts in the middle; their page can
  /// say more later.
  static final Score _newPersonCloseness = Score(5);

  /// What the form held when it opened, to tell real edits apart.
  late InteractionFormHolderState _baseline = state;

  /// Whether leaving now would lose something the user did.
  bool get hasChanges => state != _baseline;

  /// A new interaction, now (or on a past [day]), optionally with
  /// [personId] already picked (logging from a person's page).
  /// [personIds] are picked from the start too (logging a plan).
  void startNew({
    String? personId,
    Set<String> personIds = const {},
    LocalDate? day,
  }) => _start(
    InteractionFormHolderState(
      moment: startMoment(_clock, day: day),
      participantIds: {?personId, ...personIds},
    ),
  );

  void startEdit(Interaction interaction) {
    final mood = interaction.moodAfter;
    _start(
      InteractionFormHolderState(
        editingId: interaction.id,
        moment: interaction.moment,
        participantIds: interaction.participantIds,
        type: interaction.type,
        rating: interaction.rating,
        wentWell: interaction.wentWell ?? '',
        doDifferently: interaction.doDifferently ?? '',
        tagIds: {for (final tag in interaction.tags) tag.id},
        showsMoodAfter: mood != null,
        moodScore: mood?.score,
        moodTagIds: {for (final tag in mood?.tags ?? const <Tag>[]) tag.id},
        moodNote: mood?.note ?? '',
      ),
    );
  }

  void _start(InteractionFormHolderState form) {
    _baseline = form;
    emit(form);
  }

  void togglePerson(String personId) => emit(
    state.copyWith(participantIds: _toggled(state.participantIds, personId)),
  );

  /// Adds someone new with just [name] and picks them. Returns false if
  /// they couldn't be saved.
  Future<bool> addPerson(String name) async {
    final result = await _people.create(
      PersonInput(name: name, closeness: _newPersonCloseness),
    );
    return result.match((_) => false, (person) {
      if (!isClosed) {
        emit(
          state.copyWith(participantIds: {...state.participantIds, person.id}),
        );
      }
      return true;
    });
  }

  void setType(InteractionType type) => emit(state.copyWith(type: type));

  /// Tapping the picked rating again clears it: the rating is optional.
  void setRating(Score rating) =>
      emit(state.copyWith(rating: rating == state.rating ? null : rating));

  void setWentWell(String text) =>
      emit(state.copyWith(wentWell: _capped(text)));

  void setDoDifferently(String text) =>
      emit(state.copyWith(doDifferently: _capped(text)));

  void toggleTag(String tagId) =>
      emit(state.copyWith(tagIds: _toggled(state.tagIds, tagId)));

  /// Finds or creates an interaction or mistake tag and picks it.
  Future<bool> addTag(TagKind kind, String label) async {
    final tag = await _findOrCreate(kind, label);
    if (tag == null) return false;
    if (!isClosed) emit(state.copyWith(tagIds: {...state.tagIds, tag.id}));
    return true;
  }

  /// Sets the time from a wall-clock [wall] time, read in the interaction's
  /// own offset. Returns false, changing nothing, for a future time.
  bool setWallTime(DateTime wall) {
    final moment = LocalMoment.fromLocal(wall, state.moment.offset);
    if (moment.utc.isAfter(_clock.nowUtc())) return false;
    emit(state.copyWith(moment: moment));
    return true;
  }

  void showMoodAfter() => emit(state.copyWith(showsMoodAfter: true));

  /// Closes the section and forgets what was in it. When editing, saving
  /// then unlinks the mood (it stays on the timeline; vault: Mood log).
  void removeMoodAfter() => emit(
    state.copyWith(
      showsMoodAfter: false,
      moodScore: null,
      moodTagIds: const {},
      moodNote: '',
    ),
  );

  void setMoodScore(Score score) => emit(state.copyWith(moodScore: score));

  void toggleMoodTag(String tagId) =>
      emit(state.copyWith(moodTagIds: _toggled(state.moodTagIds, tagId)));

  Future<bool> addMoodTag(String label) async {
    final tag = await _findOrCreate(TagKind.mood, label);
    if (tag == null) return false;
    if (!isClosed) {
      emit(state.copyWith(moodTagIds: {...state.moodTagIds, tag.id}));
    }
    return true;
  }

  void setMoodNote(String note) =>
      emit(state.copyWith(moodNote: _capped(note)));

  Future<Tag?> _findOrCreate(TagKind kind, String label) async {
    if (TagLabel.normalise(label).isEmpty) return null;
    final result = await _tags.findOrCreate(kind, label);
    return result.match((_) => null, (tag) => tag);
  }

  static Set<String> _toggled(Set<String> ids, String id) {
    final next = {...ids};
    if (!next.remove(id)) next.add(id);
    return next;
  }

  static String _capped(String text) =>
      text.length > textMaxLength ? text.substring(0, textMaxLength) : text;
}
