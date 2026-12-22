import 'dart:async';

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
  InteractionFormHolderCubit(this._people, this._tags, this._moods, this._clock)
    : super(InteractionFormHolderState(moment: LocalMoment.now(_clock)));

  final IPersonRepository _people;
  final ITagRepository _tags;
  final IMoodRepository _moods;
  final Clock _clock;

  /// A mood logged this shortly before an interaction may be the one felt
  /// after it, just logged first (vault: D052).
  static const Duration recentMoodWindow = Duration(minutes: 60);

  /// Room for a few honest sentences, the same as a mood note.
  static const int textMaxLength = 800;

  /// A person added from the picker starts in the middle; their page can
  /// say more later.
  static final Score _newPersonCloseness = Score(5);

  /// What the form held when it opened, to tell real edits apart.
  late InteractionFormHolderState _baseline = state;

  /// Whether leaving now would lose something the user did.
  bool get hasChanges => state != _baseline;

  /// Whether the interaction being edited has a mood after saved with it,
  /// whatever the form says now.
  bool get hasSavedMood => _baseline.savedMood != null;

  /// A new interaction, now (or on a past [day]), optionally with
  /// [personId] already picked (logging from a person's page).
  /// [personIds] are picked from the start too (logging a plan).
  void startNew({
    String? personId,
    Set<String> personIds = const {},
    LocalDate? day,
  }) {
    final isToday = day == null || day == LocalMoment.now(_clock).date;
    _start(
      InteractionFormHolderState(
        moment: startMoment(_clock, day: day),
        participantIds: {?personId, ...personIds},
        isNow: isToday,
        isToday: isToday,
      ),
    );
    if (isToday) unawaited(_findRecentMood());
  }

  /// Looks for the newest mood of the last [recentMoodWindow] that belongs
  /// to no interaction. Finding one isn't an edit by the user, so it joins
  /// the baseline too.
  Future<void> _findRecentMood() async {
    final now = LocalMoment.now(_clock);
    final since = LocalMoment(
      utc: now.utc.subtract(recentMoodWindow),
      offset: now.offset,
    );
    // From the day the window starts on: just after midnight that is
    // yesterday.
    final result = await _moods.watchDays(since.date, now.date).first;
    final recent = result
        .getOrElse((_) => const [])
        .where(
          (mood) =>
              mood.interactionId == null &&
              !mood.moment.utc.isBefore(since.utc) &&
              !mood.moment.utc.isAfter(now.utc),
        )
        .lastOrNull;
    if (recent == null || isClosed) return;
    _baseline = _baseline.copyWith(recentMood: recent);
    emit(state.copyWith(recentMood: recent));
  }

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
        moodScore: mood?.score,
        savedMood: mood,
        isNow: false,
        isToday: interaction.moment.date == LocalMoment.now(_clock).date,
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
    emit(
      state.copyWith(
        moment: moment,
        isNow: false,
        isToday: moment.date == LocalMoment.now(_clock).date,
      ),
    );
    return true;
  }

  /// Tapping the shown number again clears it. When editing, saving then
  /// unlinks the mood (it stays on the timeline; vault: Mood log).
  ///
  /// Another number than the recent mood's lets go of that one: it was true
  /// when it was logged, and this is how it feels now.
  void setMoodScore(Score score) => emit(
    state.copyWith(
      moodScore: score == state.shownMoodScore ? null : score,
      usesRecentMood: false,
    ),
  );

  /// Takes the recent mood as the mood after, instead of a second one.
  void useRecentMood() =>
      emit(state.copyWith(usesRecentMood: true, moodScore: null));

  /// The saved mood was edited (or with null, deleted) in its own sheet.
  /// That is stored already, so it is no unsaved change here.
  void savedMoodChanged(MoodEntry? mood) {
    _baseline = _baseline.copyWith(savedMood: mood, moodScore: mood?.score);
    emit(state.copyWith(savedMood: mood, moodScore: mood?.score));
  }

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
