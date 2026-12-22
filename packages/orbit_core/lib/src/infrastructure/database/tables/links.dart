import 'package:drift/drift.dart';
import 'package:orbit_core/src/infrastructure/database/tables/interactions.dart';
import 'package:orbit_core/src/infrastructure/database/tables/mood_entries.dart';
import 'package:orbit_core/src/infrastructure/database/tables/people.dart';
import 'package:orbit_core/src/infrastructure/database/tables/plans.dart';
import 'package:orbit_core/src/infrastructure/database/tables/sync_metadata.dart';
import 'package:orbit_core/src/infrastructure/database/tables/tags.dart';

// Link tables: the two IDs are the primary key. Removing a link sets
// `deleted_at`; adding it again clears it.

/// Groups, roles, traits, habits, feelings and appearance of a person.
@DataClassName('PersonTagRow')
@TableIndex(name: 'person_tags_tag', columns: {#tagId})
class PersonTags extends Table with SyncMetadata {
  TextColumn get personId =>
      text().references(People, #id, initiallyDeferred: true)();

  TextColumn get tagId =>
      text().references(Tags, #id, initiallyDeferred: true)();

  @override
  Set<Column<Object>> get primaryKey => {personId, tagId};
}

/// Who took part in an interaction.
@DataClassName('InteractionParticipantRow')
@TableIndex(name: 'interaction_participants_person', columns: {#personId})
class InteractionParticipants extends Table with SyncMetadata {
  TextColumn get interactionId =>
      text().references(Interactions, #id, initiallyDeferred: true)();

  TextColumn get personId =>
      text().references(People, #id, initiallyDeferred: true)();

  @override
  Set<Column<Object>> get primaryKey => {interactionId, personId};
}

/// Interaction and mistake tags on an interaction.
@DataClassName('InteractionTagRow')
@TableIndex(name: 'interaction_tags_tag', columns: {#tagId})
class InteractionTags extends Table with SyncMetadata {
  TextColumn get interactionId =>
      text().references(Interactions, #id, initiallyDeferred: true)();

  TextColumn get tagId =>
      text().references(Tags, #id, initiallyDeferred: true)();

  @override
  Set<Column<Object>> get primaryKey => {interactionId, tagId};
}

/// Mood tags on a mood entry.
@DataClassName('MoodTagRow')
@TableIndex(name: 'mood_tags_tag', columns: {#tagId})
class MoodTags extends Table with SyncMetadata {
  TextColumn get moodEntryId =>
      text().references(MoodEntries, #id, initiallyDeferred: true)();

  TextColumn get tagId =>
      text().references(Tags, #id, initiallyDeferred: true)();

  @override
  Set<Column<Object>> get primaryKey => {moodEntryId, tagId};
}

/// Who a plan is with.
@DataClassName('PlanPersonRow')
@TableIndex(name: 'plan_people_person', columns: {#personId})
class PlanPeople extends Table with SyncMetadata {
  TextColumn get planId =>
      text().references(Plans, #id, initiallyDeferred: true)();

  TextColumn get personId =>
      text().references(People, #id, initiallyDeferred: true)();

  @override
  Set<Column<Object>> get primaryKey => {planId, personId};
}
