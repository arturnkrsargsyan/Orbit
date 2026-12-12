import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:orbit_core/orbit_core.dart';

part 'mood_form_holder_cubit.freezed.dart';
part 'mood_form_holder_state.dart';

/// Holds what the mood sheet edits: score, tags, note and time.
@injectable
class MoodFormHolderCubit extends Cubit<MoodFormHolderState> {
  MoodFormHolderCubit(this._tags, this._clock)
    : super(MoodFormHolderState(moment: LocalMoment.now(_clock)));

  final ITagRepository _tags;
  final Clock _clock;

  static const int noteMaxLength = 800;

  /// A new mood, optionally with [score] already picked. On a past [day] the
  /// time starts at the current time of day on that day.
  void startNew({Score? score, LocalDate? day}) {
    final now = LocalMoment.now(_clock);
    var moment = now;
    if (day != null && day != now.date) {
      final wall = now.wallTime;
      moment = LocalMoment.fromLocal(
        DateTime(day.year, day.month, day.day, wall.hour, wall.minute),
        now.offset,
      );
    }
    emit(MoodFormHolderState(moment: moment, score: score));
  }

  void startEdit(MoodEntry entry) => emit(
    MoodFormHolderState(
      editingId: entry.id,
      moment: entry.moment,
      score: entry.score,
      tagIds: {for (final tag in entry.tags) tag.id},
      note: entry.note ?? '',
    ),
  );

  void setScore(Score score) => emit(state.copyWith(score: score));

  void toggleTag(String tagId) {
    final tagIds = {...state.tagIds};
    if (!tagIds.remove(tagId)) tagIds.add(tagId);
    emit(state.copyWith(tagIds: tagIds));
  }

  void setNote(String note) => emit(
    state.copyWith(
      note: note.length > noteMaxLength
          ? note.substring(0, noteMaxLength)
          : note,
    ),
  );

  /// Sets the time from a wall-clock [wall] time, read in the mood's own
  /// offset (as lived). Returns false, changing nothing, for a future time.
  bool setWallTime(DateTime wall) {
    final moment = LocalMoment.fromLocal(wall, state.moment.offset);
    if (moment.utc.isAfter(_clock.nowUtc())) return false;
    emit(state.copyWith(moment: moment));
    return true;
  }

  /// Finds or creates the mood tag [label] and selects it. Returns false if
  /// it couldn't be saved.
  Future<bool> addTag(String label) async {
    if (TagLabel.normalise(label).isEmpty) return false;
    final result = await _tags.findOrCreate(TagKind.mood, label);
    return result.match((_) => false, (tag) {
      if (isClosed) return true;
      emit(state.copyWith(tagIds: {...state.tagIds, tag.id}));
      return true;
    });
  }
}
