import 'package:orbit_core/orbit_core.dart';
import 'package:orbit_core/src/infrastructure/database/orbit_database.dart';
import 'package:orbit_core/src/infrastructure/database/record_stamper.dart';
import 'package:orbit_core/src/infrastructure/interactions/interaction_mapper.dart';
import 'package:orbit_core/src/infrastructure/moods/mood_mapper.dart';
import 'package:orbit_core/src/infrastructure/people/person_mapper.dart';
import 'package:orbit_core/src/infrastructure/relations/relation_mapper.dart';
import 'package:orbit_core/src/infrastructure/tags/tag_mapper.dart';
import 'package:test/test.dart';

/// The mappers are pure, so these run without a database.
void main() {
  const change = ChangeStamp(updatedAt: 2000, hlc: 'hlc-1', deviceId: 'dev');
  const insert = NewRecordStamp(id: 'new-id', createdAt: 2000, change: change);
  const tag = Tag(id: 't1', kind: TagKind.role, label: 'Friend');

  // 20:00 on 11 Dec 2026 in Manila (UTC+8) is 12:00 UTC.
  final manila = LocalMoment.fromLocal(
    DateTime(2026, 12, 11, 20),
    const Duration(hours: 8),
  );

  PersonRow personRow({int closeness = 7, int? desiredCloseness}) => PersonRow(
    createdAt: 1000,
    updatedAt: 1000,
    hlc: 'hlc-0',
    deviceId: 'dev',
    changeSeq: 1,
    id: 'p1',
    name: 'Anna',
    closeness: closeness,
    desiredCloseness: desiredCloseness,
    birthDay: 4,
    birthMonth: 7,
    metYear: 2019,
    archivedAt: 5000,
  );

  group('PersonMapper', () {
    test('turns a row into a Person with value objects', () {
      final person = PersonMapper.toDomain(
        personRow(desiredCloseness: 9),
        tags: const [tag],
      );

      expect(person.closeness, Score(7));
      expect(person.desiredCloseness, Score(9));
      expect(person.birthday, PartialDate(day: 4, month: 7));
      expect(person.metDate, PartialDate(year: 2019));
      expect(person.createdAt, DateTime.utc(1970, 1, 1, 0, 0, 1));
      expect(person.createdAt.isUtc, isTrue);
      expect(person.archivedAt!.millisecondsSinceEpoch, 5000);
      expect(person.tags, const [tag]);
    });

    test('keeps an empty desired closeness empty', () {
      expect(
        PersonMapper.toDomain(personRow(), tags: const []).desiredCloseness,
        isNull,
      );
    });

    test('a score out of range in a row throws (guard() reports it)', () {
      expect(
        () => PersonMapper.toDomain(personRow(closeness: 11), tags: const []),
        throwsRangeError,
      );
    });

    test('toInsert stores scores as ints and blank text as null', () {
      final companion = PersonMapper.toInsert(
        PersonInput(
          name: ' Anna ',
          closeness: Score(6),
          desiredCloseness: Score(8),
          howWeMet: '   ',
          notes: ' Likes tea ',
          birthday: PartialDate(day: 4, month: 7),
        ),
        name: 'Anna',
        stamp: insert,
      );

      expect(companion.id.value, 'new-id');
      expect(companion.name.value, 'Anna');
      expect(companion.closeness.value, 6);
      expect(companion.desiredCloseness.value, 8);
      expect(companion.howWeMet.value, isNull);
      expect(companion.notes.value, 'Likes tea');
      expect(companion.birthDay.value, 4);
      expect(companion.birthYear.value, isNull);
      expect(companion.createdAt.value, 2000);
      expect(companion.hlc.value, 'hlc-1');
    });

    test('toUpdate writes cleared fields as null and leaves id alone', () {
      final companion = PersonMapper.toUpdate(
        PersonInput(name: 'Anna', closeness: Score(6)),
        name: 'Anna',
        stamp: change,
      );

      expect(companion.id.present, isFalse);
      expect(companion.createdAt.present, isFalse);
      expect(companion.desiredCloseness.present, isTrue);
      expect(companion.desiredCloseness.value, isNull);
      expect(companion.notes.present, isTrue);
      expect(companion.updatedAt.value, 2000);
    });
  });

  group('MoodMapper', () {
    final row = MoodEntryRow(
      createdAt: 1000,
      updatedAt: 1000,
      hlc: 'hlc-0',
      deviceId: 'dev',
      changeSeq: 1,
      id: 'm1',
      occurredAt: manila.utcMillis,
      utcOffsetMinutes: manila.offsetMinutes,
      score: 4,
      note: 'tired',
      interactionId: 'i1',
    );

    test('turns a row into a MoodEntry on its own offset', () {
      final mood = MoodMapper.toDomain(row, tags: const []);

      expect(mood.score, Score(4));
      expect(mood.moment.utcMillis, manila.utcMillis);
      expect(mood.moment.offset, const Duration(hours: 8));
      expect(mood.note, 'tired');
      expect(mood.interactionId, 'i1');
    });

    test('toInsert and toUpdate store the score and moment', () {
      final input = MoodInput(moment: manila, score: Score(9), note: '  ');

      final inserted = MoodMapper.toInsert(input, insert);
      expect(inserted.score.value, 9);
      expect(inserted.occurredAt.value, manila.utcMillis);
      expect(inserted.utcOffsetMinutes.value, 480);
      expect(inserted.note.value, isNull);
      expect(inserted.interactionId.present, isFalse);

      final updated = MoodMapper.toUpdate(input, change);
      expect(updated.score.value, 9);
      expect(updated.id.present, isFalse);
    });

    test('a mood after is linked on insert and keeps its link on update', () {
      final mood = WrittenMoodAfter(score: Score(8), note: 'better');

      final inserted = MoodMapper.moodAfterToInsert(
        mood,
        interactionId: 'i1',
        moment: manila,
        stamp: insert,
      );
      expect(inserted.interactionId.value, 'i1');
      expect(inserted.score.value, 8);
      expect(inserted.occurredAt.value, manila.utcMillis);

      final updated = MoodMapper.moodAfterToUpdate(
        mood,
        moment: manila,
        stamp: change,
      );
      expect(updated.interactionId.present, isFalse);
      expect(updated.note.value, 'better');
    });
  });

  group('InteractionMapper', () {
    InteractionRow row({int? rating}) => InteractionRow(
      createdAt: 1000,
      updatedAt: 1000,
      hlc: 'hlc-0',
      deviceId: 'dev',
      changeSeq: 1,
      id: 'i1',
      occurredAt: manila.utcMillis,
      utcOffsetMinutes: manila.offsetMinutes,
      type: InteractionType.call,
      rating: rating,
      wentWell: 'laughed',
    );

    test('turns a row and its linked data into an Interaction', () {
      final interaction = InteractionMapper.toDomain(
        row(rating: 7),
        participantIds: const {'p1', 'p2'},
        tags: const [tag],
        moodAfter: null,
      );

      expect(interaction.rating, Score(7));
      expect(interaction.type, InteractionType.call);
      expect(interaction.moment.offset, const Duration(hours: 8));
      expect(interaction.participantIds, {'p1', 'p2'});
      expect(interaction.wentWell, 'laughed');
      expect(interaction.tags, const [tag]);
    });

    test('an unrated interaction stays unrated', () {
      final interaction = InteractionMapper.toDomain(
        row(),
        participantIds: const {'p1'},
        tags: const [],
        moodAfter: null,
      );
      expect(interaction.rating, isNull);
    });

    test('toInsert and toUpdate store the rating as an int', () {
      final input = InteractionInput(
        moment: manila,
        participantIds: const {'p1'},
        rating: Score(5),
        doDifferently: ' ',
      );

      final inserted = InteractionMapper.toInsert(input, insert);
      expect(inserted.rating.value, 5);
      expect(inserted.type.value, InteractionType.inPerson);
      expect(inserted.doDifferently.value, isNull);

      final updated = InteractionMapper.toUpdate(
        input.copyWith(rating: null),
        change,
      );
      expect(updated.rating.present, isTrue);
      expect(updated.rating.value, isNull);
    });
  });

  group('RelationMapper', () {
    const label = Tag(id: 'r1', kind: TagKind.relation, label: 'teacher');

    test('turns a row and its label into a Relation', () {
      final relation = RelationMapper.toDomain(
        const RelationRow(
          createdAt: 1000,
          updatedAt: 1000,
          hlc: 'hlc-0',
          deviceId: 'dev',
          changeSeq: 1,
          id: 'rel1',
          fromPersonId: 'p1',
          toPersonId: 'p2',
          labelTagId: 'r1',
        ),
        label: label,
      );

      expect(relation.fromPersonId, 'p1');
      expect(relation.toPersonId, 'p2');
      expect(relation.label, label);
      expect(relation.note, isNull);
    });

    test('toInsert and toUpdate clean the note', () {
      const input = RelationInput(
        fromPersonId: 'p1',
        toPersonId: 'p2',
        labelTagId: 'r1',
        note: ' since school ',
      );

      expect(RelationMapper.toInsert(input, insert).note.value, 'since school');
      expect(RelationMapper.toUpdate(input, change).labelTagId.value, 'r1');
    });
  });

  group('TagMapper', () {
    test('converts rows and writes', () {
      const row = TagRow(
        createdAt: 1000,
        updatedAt: 1000,
        hlc: 'hlc-0',
        deviceId: 'dev',
        changeSeq: 1,
        id: 't1',
        label: 'Friend',
        kind: TagKind.role,
      );
      expect(TagMapper.toDomain(row), tag);

      final inserted = TagMapper.toInsert(TagKind.mood, 'calm', insert);
      expect(inserted.kind.value, TagKind.mood);
      expect(inserted.label.value, 'calm');

      final renamed = TagMapper.toRename('Calm', change);
      expect(renamed.label.value, 'Calm');
      expect(renamed.kind.present, isFalse);
    });
  });
}
