import 'package:drift/drift.dart';
import 'package:orbit_core/src/domain/core/value_objects/local_moment.dart';
import 'package:orbit_core/src/domain/core/value_objects/score.dart';
import 'package:orbit_core/src/domain/interactions/interaction_input.dart';
import 'package:orbit_core/src/domain/moods/mood_entry.dart';
import 'package:orbit_core/src/domain/moods/mood_input.dart';
import 'package:orbit_core/src/domain/tags/tag.dart';
import 'package:orbit_core/src/infrastructure/core/text_cleaning.dart';
import 'package:orbit_core/src/infrastructure/database/orbit_database.dart';
import 'package:orbit_core/src/infrastructure/database/record_stamper.dart';

/// Converts between [MoodEntry] and the `mood_entries` table, for moods
/// logged on their own and "mood after" an interaction. Pure: linked data
/// (tags) is loaded by the caller and passed in.
abstract final class MoodMapper {
  static MoodEntry toDomain(MoodEntryRow row, {required List<Tag> tags}) =>
      MoodEntry(
        id: row.id,
        moment: LocalMoment.fromStorage(row.occurredAt, row.utcOffsetMinutes),
        score: Score(row.score),
        note: row.note,
        tags: tags,
        interactionId: row.interactionId,
      );

  static MoodEntriesCompanion toInsert(MoodInput input, NewRecordStamp stamp) =>
      _insert(input.moment, input.score, input.note, stamp);

  static MoodEntriesCompanion toUpdate(MoodInput input, ChangeStamp stamp) =>
      _update(input.moment, input.score, input.note, stamp);

  /// A "mood after", saved at the interaction's [moment] and linked to it.
  static MoodEntriesCompanion moodAfterToInsert(
    WrittenMoodAfter mood, {
    required String interactionId,
    required LocalMoment moment,
    required NewRecordStamp stamp,
  }) => _insert(
    moment,
    mood.score,
    mood.note,
    stamp,
  ).copyWith(interactionId: Value(interactionId));

  /// A "mood after", moved along with the interaction's [moment].
  static MoodEntriesCompanion moodAfterToUpdate(
    WrittenMoodAfter mood, {
    required LocalMoment moment,
    required ChangeStamp stamp,
  }) => _update(moment, mood.score, mood.note, stamp);

  /// A mood logged on its own becoming a "mood after": linked, and moved to
  /// the interaction's [moment]. What it says stays untouched.
  static MoodEntriesCompanion existingMoodAfterToUpdate({
    required String interactionId,
    required LocalMoment moment,
    required ChangeStamp stamp,
  }) => MoodEntriesCompanion(
    interactionId: Value(interactionId),
    occurredAt: Value(moment.utcMillis),
    utcOffsetMinutes: Value(moment.offsetMinutes),
    updatedAt: Value(stamp.updatedAt),
    hlc: Value(stamp.hlc),
    deviceId: Value(stamp.deviceId),
  );

  static MoodEntriesCompanion _insert(
    LocalMoment moment,
    Score score,
    String? note,
    NewRecordStamp stamp,
  ) => MoodEntriesCompanion.insert(
    id: stamp.id,
    occurredAt: moment.utcMillis,
    utcOffsetMinutes: moment.offsetMinutes,
    score: score.value,
    note: Value(cleanText(note)),
    createdAt: stamp.createdAt,
    updatedAt: stamp.change.updatedAt,
    hlc: stamp.change.hlc,
    deviceId: stamp.change.deviceId,
  );

  static MoodEntriesCompanion _update(
    LocalMoment moment,
    Score score,
    String? note,
    ChangeStamp stamp,
  ) => MoodEntriesCompanion(
    occurredAt: Value(moment.utcMillis),
    utcOffsetMinutes: Value(moment.offsetMinutes),
    score: Value(score.value),
    note: Value(cleanText(note)),
    updatedAt: Value(stamp.updatedAt),
    hlc: Value(stamp.hlc),
    deviceId: Value(stamp.deviceId),
  );
}
