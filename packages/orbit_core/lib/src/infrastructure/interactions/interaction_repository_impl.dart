import 'package:drift/drift.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:orbit_core/src/domain/core/result.dart';
import 'package:orbit_core/src/domain/core/value_objects/local_date.dart';
import 'package:orbit_core/src/domain/core/value_objects/local_moment.dart';
import 'package:orbit_core/src/domain/core/value_objects/score.dart';
import 'package:orbit_core/src/domain/interactions/i_interaction_repository.dart';
import 'package:orbit_core/src/domain/interactions/interaction.dart';
import 'package:orbit_core/src/domain/interactions/interaction_input.dart';
import 'package:orbit_core/src/domain/tags/tag_kind.dart';
import 'package:orbit_core/src/infrastructure/core/guard.dart';
import 'package:orbit_core/src/infrastructure/database/database_watch.dart';
import 'package:orbit_core/src/infrastructure/database/link_writer.dart';
import 'package:orbit_core/src/infrastructure/database/local_day_filter.dart';
import 'package:orbit_core/src/infrastructure/database/orbit_database.dart';
import 'package:orbit_core/src/infrastructure/database/record_stamper.dart';
import 'package:orbit_core/src/infrastructure/database/tag_loading.dart';
import 'package:orbit_core/src/infrastructure/interactions/interaction_mapper.dart';
import 'package:orbit_core/src/infrastructure/moods/mood_loading.dart';
import 'package:orbit_core/src/infrastructure/moods/mood_mapper.dart';

@LazySingleton(as: IInteractionRepository)
class InteractionRepositoryImpl implements IInteractionRepository {
  InteractionRepositoryImpl(this._db, this._stamper) : _links = LinkWriter(_db);

  final OrbitDatabase _db;
  final RecordStamper _stamper;
  final LinkWriter _links;

  static const _tagKinds = {TagKind.interaction, TagKind.mistake};

  Set<TableInfo<Table, Object?>> get _tables => {
    _db.interactions,
    _db.interactionParticipants,
    _db.interactionTags,
    _db.tags,
    _db.moodEntries,
    _db.moodTags,
  };

  @override
  Stream<Result<List<Interaction>>> watchDays(LocalDate from, LocalDate to) =>
      _db.watchLoad(_tables, 'load interactions', () async {
        final rows =
            await (_db.select(_db.interactions)
                  ..where(
                    (i) =>
                        i.deletedAt.isNull() &
                        localDayFilter(
                          i.occurredAt,
                          i.utcOffsetMinutes,
                          from,
                          to,
                        ),
                  )
                  ..orderBy([(i) => OrderingTerm.asc(i.occurredAt)]))
                .get();
        return _complete(rows);
      });

  @override
  Stream<Result<List<Interaction>>> watchAll() =>
      _db.watchLoad(_tables, 'load interactions', () async {
        final rows =
            await (_db.select(_db.interactions)
                  ..where((i) => i.deletedAt.isNull())
                  ..orderBy([(i) => OrderingTerm.asc(i.occurredAt)]))
                .get();
        return _complete(rows);
      });

  @override
  Stream<Result<List<Interaction>>> watchForPerson(String personId) =>
      _db.watchLoad(_tables, 'load interactions', () async {
        final p = _db.interactionParticipants;
        final withPerson = _db.selectOnly(p)
          ..addColumns([p.interactionId])
          ..where(p.personId.equals(personId) & p.deletedAt.isNull());
        final rows =
            await (_db.select(_db.interactions)
                  ..where(
                    (i) => i.deletedAt.isNull() & i.id.isInQuery(withPerson),
                  )
                  ..orderBy([(i) => OrderingTerm.desc(i.occurredAt)]))
                .get();
        return _complete(rows);
      });

  @override
  Stream<Result<Interaction>> watch(String id) =>
      _db.watchLoad(_tables, 'load the interaction', () => _load(id));

  @override
  Stream<Result<Map<String, LocalMoment>>> watchLastContacts() => _db.watchLoad(
    {_db.interactions, _db.interactionParticipants},
    'load last contacts',
    () async {
      // With MAX(), SQLite takes the other bare columns from the same row,
      // so the offset belongs to the latest interaction.
      final rows = await _db
          .customSelect(
            'SELECT p.person_id AS person_id, MAX(i.occurred_at) AS occurred_at, '
            'i.utc_offset_minutes AS offset_minutes '
            'FROM interaction_participants p '
            'JOIN interactions i ON i.id = p.interaction_id '
            'WHERE p.deleted_at IS NULL AND i.deleted_at IS NULL '
            'GROUP BY p.person_id',
          )
          .get();
      return {
        for (final row in rows)
          row.read<String>('person_id'): LocalMoment.fromStorage(
            row.read<int>('occurred_at'),
            row.read<int>('offset_minutes'),
          ),
      };
    },
  );

  @override
  Stream<Result<Map<String, List<Score>>>> watchRecentRatings({
    int perPerson = 3,
  }) => _db.watchLoad(
    {_db.interactions, _db.interactionParticipants},
    'load recent ratings',
    () async {
      // ROW_NUMBER numbers each person's rated interactions, newest first,
      // so one query returns the latest few for everyone.
      final rows = await _db
          .customSelect(
            'SELECT person_id, rating FROM ('
            '  SELECT p.person_id AS person_id, i.rating AS rating, '
            '  ROW_NUMBER() OVER ('
            '    PARTITION BY p.person_id ORDER BY i.occurred_at DESC'
            '  ) AS position '
            '  FROM interaction_participants p '
            '  JOIN interactions i ON i.id = p.interaction_id '
            '  WHERE p.deleted_at IS NULL AND i.deleted_at IS NULL '
            '  AND i.rating IS NOT NULL'
            ') WHERE position <= ? ORDER BY person_id, position',
            variables: [Variable.withInt(perPerson)],
          )
          .get();
      final ratings = <String, List<Score>>{};
      for (final row in rows) {
        (ratings[row.read<String>('person_id')] ??= []).add(
          Score(row.read<int>('rating')),
        );
      }
      return ratings;
    },
  );

  @override
  FutureResult<Interaction> create(InteractionInput input) => guard(
    'save the interaction',
    () => _db.transaction(() async {
      await _validate(input);
      final stamp = _stamper.forInsert();
      await _db
          .into(_db.interactions)
          .insert(InteractionMapper.toInsert(input, stamp));
      await _writeLinks(stamp.id, input, stamp.change);
      switch (input.moodAfter) {
        case null:
          break;
        case final WrittenMoodAfter mood:
          await _insertMoodAfter(stamp.id, input.moment, mood);
        case ExistingMoodAfter(:final moodId):
          await _linkMood(moodId, stamp.id, input.moment);
      }
      return _load(stamp.id);
    }),
  );

  @override
  FutureResult<Interaction> update(String id, InteractionInput input) => guard(
    'save the interaction',
    () => _db.transaction(() async {
      await _db.requireActive(_db.interactions, id, 'interaction');
      await _validate(input);
      final stamp = _stamper.forChange();
      await (_db.update(_db.interactions)..where((i) => i.id.equals(id))).write(
        InteractionMapper.toUpdate(input, stamp),
      );
      await _writeLinks(id, input, stamp);

      final existing = await _linkedMoods(id);
      switch (input.moodAfter) {
        case null:
          await _unlinkMoods(id, stamp);
        case final WrittenMoodAfter mood when existing.isEmpty:
          await _insertMoodAfter(id, input.moment, mood);
        case final WrittenMoodAfter mood:
          await _updateMoodAfter(existing.first.id, input.moment, mood);
        case ExistingMoodAfter(:final moodId):
          // An interaction has one mood after: an earlier one steps aside.
          await _unlinkMoods(id, stamp);
          await _linkMood(moodId, id, input.moment);
      }
      return _load(id);
    }),
  );

  @override
  FutureResult<Unit> delete(String id) => guard(
    'delete the interaction',
    () => _db.transaction(() async {
      await _db.requireActive(_db.interactions, id, 'interaction');
      final stamp = _stamper.forChange();
      await (_db.update(_db.interactions)..where((i) => i.id.equals(id))).write(
        InteractionsCompanion(
          deletedAt: Value(stamp.updatedAt),
          updatedAt: Value(stamp.updatedAt),
          hlc: Value(stamp.hlc),
          deviceId: Value(stamp.deviceId),
        ),
      );
      for (final link in [_db.participantLinks, _db.interactionTagLinks]) {
        await _links.deleteAllWhere(link, 'interaction_id', id, stamp);
      }
      await _unlinkMoods(id, stamp);
      return unit;
    }),
  );

  Future<void> _validate(InteractionInput input) async {
    if (input.participantIds.isEmpty) invalid('Pick at least one person');
    final found = await _db.activeIds(_db.people, input.participantIds);
    if (found.length != input.participantIds.length) invalid('Unknown person');
    await _db.requireTags(input.tagIds, _tagKinds);
    if (input.moodAfter case WrittenMoodAfter(:final tagIds)) {
      await _db.requireTags(tagIds, const {TagKind.mood});
    }
  }

  Future<void> _writeLinks(
    String id,
    InteractionInput input,
    ChangeStamp stamp,
  ) async {
    await _links.setLinks(
      _db.participantLinks,
      id,
      input.participantIds,
      stamp,
    );
    await _links.setLinks(_db.interactionTagLinks, id, input.tagIds, stamp);
  }

  Future<void> _insertMoodAfter(
    String interactionId,
    LocalMoment moment,
    WrittenMoodAfter mood,
  ) async {
    final stamp = _stamper.forInsert();
    await _db
        .into(_db.moodEntries)
        .insert(
          MoodMapper.moodAfterToInsert(
            mood,
            interactionId: interactionId,
            moment: moment,
            stamp: stamp,
          ),
        );
    await _links.setLinks(
      _db.moodTagLinks,
      stamp.id,
      mood.tagIds,
      stamp.change,
    );
  }

  Future<void> _updateMoodAfter(
    String moodId,
    LocalMoment moment,
    WrittenMoodAfter mood,
  ) async {
    final stamp = _stamper.forChange();
    await (_db.update(
      _db.moodEntries,
    )..where((e) => e.id.equals(moodId))).write(
      MoodMapper.moodAfterToUpdate(mood, moment: moment, stamp: stamp),
    );
    await _links.setLinks(_db.moodTagLinks, moodId, mood.tagIds, stamp);
  }

  /// Turns a mood logged on its own into the interaction's mood after. One
  /// that already belongs to another interaction is refused: taking it
  /// would quietly change that one.
  Future<void> _linkMood(
    String moodId,
    String interactionId,
    LocalMoment moment,
  ) async {
    await _db.requireActive(_db.moodEntries, moodId, 'mood');
    final linked =
        await (_db.update(
          _db.moodEntries,
        )..where((e) => e.id.equals(moodId) & e.interactionId.isNull())).write(
          MoodMapper.existingMoodAfterToUpdate(
            interactionId: interactionId,
            moment: moment,
            stamp: _stamper.forChange(),
          ),
        );
    if (linked == 0) invalid('This mood belongs to another interaction');
  }

  /// Keeps the moods but removes their link to the interaction.
  Future<void> _unlinkMoods(String interactionId, ChangeStamp stamp) =>
      (_db.update(_db.moodEntries)..where(
            (e) => e.interactionId.equals(interactionId) & e.deletedAt.isNull(),
          ))
          .write(
            MoodEntriesCompanion(
              interactionId: const Value(null),
              updatedAt: Value(stamp.updatedAt),
              hlc: Value(stamp.hlc),
              deviceId: Value(stamp.deviceId),
            ),
          );

  Future<List<MoodEntryRow>> _linkedMoods(String interactionId) =>
      (_db.select(_db.moodEntries)
            ..where(
              (e) =>
                  e.interactionId.equals(interactionId) & e.deletedAt.isNull(),
            )
            ..orderBy([(e) => OrderingTerm.asc(e.createdAt)]))
          .get();

  Future<Interaction> _load(String id) async {
    final row = await (_db.select(
      _db.interactions,
    )..where((i) => i.id.equals(id) & i.deletedAt.isNull())).getSingleOrNull();
    if (row == null) notFound('No interaction $id');
    return (await _complete([row])).single;
  }

  /// Adds participants, tags and mood after to [rows].
  Future<List<Interaction>> _complete(List<InteractionRow> rows) async {
    final ids = rows.map((r) => r.id).toList();
    if (ids.isEmpty) return const [];

    final p = _db.interactionParticipants;
    final participantRows = await (_db.select(
      p,
    )..where((l) => l.interactionId.isIn(ids) & l.deletedAt.isNull())).get();
    final participants = <String, Set<String>>{};
    for (final link in participantRows) {
      participants.putIfAbsent(link.interactionId, () => {}).add(link.personId);
    }

    final tags = await _db.linkedTags(_db.interactionTagLinks, ids);

    final moodRows =
        await (_db.select(_db.moodEntries)
              ..where((e) => e.interactionId.isIn(ids) & e.deletedAt.isNull())
              ..orderBy([(e) => OrderingTerm.asc(e.createdAt)]))
            .get();
    final moods = {
      for (final mood in (await _db.moodEntriesFrom(moodRows)).reversed)
        mood.interactionId!: mood,
    };

    return [
      for (final row in rows)
        InteractionMapper.toDomain(
          row,
          participantIds: participants[row.id] ?? const {},
          tags: tags[row.id] ?? const [],
          moodAfter: moods[row.id],
        ),
    ];
  }
}
