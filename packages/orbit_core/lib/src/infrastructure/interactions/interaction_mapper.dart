import 'package:drift/drift.dart';
import 'package:orbit_core/src/domain/core/value_objects/local_moment.dart';
import 'package:orbit_core/src/domain/core/value_objects/score.dart';
import 'package:orbit_core/src/domain/interactions/interaction.dart';
import 'package:orbit_core/src/domain/interactions/interaction_input.dart';
import 'package:orbit_core/src/domain/moods/mood_entry.dart';
import 'package:orbit_core/src/domain/tags/tag.dart';
import 'package:orbit_core/src/infrastructure/core/text_cleaning.dart';
import 'package:orbit_core/src/infrastructure/database/orbit_database.dart';
import 'package:orbit_core/src/infrastructure/database/record_stamper.dart';

/// Converts between [Interaction] and the `interactions` table. Pure:
/// linked data (participants, tags, mood after) is loaded by the repository
/// and passed in. The mood after is written by `MoodMapper`.
abstract final class InteractionMapper {
  static Interaction toDomain(
    InteractionRow row, {
    required Set<String> participantIds,
    required List<Tag> tags,
    required MoodEntry? moodAfter,
  }) => Interaction(
    id: row.id,
    moment: LocalMoment.fromStorage(row.occurredAt, row.utcOffsetMinutes),
    type: row.type,
    participantIds: participantIds,
    rating: row.rating == null ? null : Score(row.rating!),
    wentWell: row.wentWell,
    doDifferently: row.doDifferently,
    tags: tags,
    moodAfter: moodAfter,
  );

  static InteractionsCompanion toInsert(
    InteractionInput input,
    NewRecordStamp stamp,
  ) => InteractionsCompanion.insert(
    id: stamp.id,
    occurredAt: input.moment.utcMillis,
    utcOffsetMinutes: input.moment.offsetMinutes,
    type: input.type,
    rating: Value(input.rating?.value),
    wentWell: Value(cleanText(input.wentWell)),
    doDifferently: Value(cleanText(input.doDifferently)),
    createdAt: stamp.createdAt,
    updatedAt: stamp.change.updatedAt,
    hlc: stamp.change.hlc,
    deviceId: stamp.change.deviceId,
  );

  static InteractionsCompanion toUpdate(
    InteractionInput input,
    ChangeStamp stamp,
  ) => InteractionsCompanion(
    occurredAt: Value(input.moment.utcMillis),
    utcOffsetMinutes: Value(input.moment.offsetMinutes),
    type: Value(input.type),
    rating: Value(input.rating?.value),
    wentWell: Value(cleanText(input.wentWell)),
    doDifferently: Value(cleanText(input.doDifferently)),
    updatedAt: Value(stamp.updatedAt),
    hlc: Value(stamp.hlc),
    deviceId: Value(stamp.deviceId),
  );
}
