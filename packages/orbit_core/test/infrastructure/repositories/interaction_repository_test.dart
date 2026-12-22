import 'package:orbit_core/orbit_core.dart';
import 'package:test/test.dart';

import 'harness.dart';

void main() {
  late Harness h;
  late Person anna;
  late Person ben;

  setUp(() async {
    h = Harness();
    anna = await h.person('Anna');
    ben = await h.person('Ben');
  });
  tearDown(() => h.close());

  LocalMoment at(int day, int hour) => LocalMoment.fromLocal(
    DateTime(2026, 12, day, hour),
    const Duration(hours: 4),
  );

  test('saves everything together, including the mood after', () async {
    final work = await h.tag(TagKind.interaction, 'work');
    final defensive = await h.tag(TagKind.mistake, 'got defensive');
    final calm = await h.tag(TagKind.mood, 'calm');

    final saved = (await h.interactions.create(
      InteractionInput(
        moment: at(11, 18),
        participantIds: {anna.id, ben.id},
        type: InteractionType.call,
        rating: Score(6),
        wentWell: 'Listened',
        doDifferently: 'Ask more questions',
        tagIds: {work.id, defensive.id},
        moodAfter: MoodAfterInput(score: Score(7), tagIds: {calm.id}),
      ),
    )).orThrow();

    expect(saved.participantIds, {anna.id, ben.id});
    expect(saved.interactionTags.single.label, 'work');
    expect(saved.mistakeTags.single.label, 'got defensive');
    expect(saved.moodAfter!.score, Score(7));
    expect(saved.moodAfter!.moment, at(11, 18));

    final moods = await h.moods
        .watchDays(LocalDate(2026, 12, 11), LocalDate(2026, 12, 11))
        .firstValue();
    expect(
      moods.single.interactionId,
      saved.id,
      reason: 'also on the timeline',
    );
  });

  test('only "who" is required', () async {
    final saved = (await h.interactions.create(
      InteractionInput(moment: at(11, 9), participantIds: {anna.id}),
    )).orThrow();
    expect(saved.type, InteractionType.inPerson);
    expect(saved.rating, isNull);

    final empty = await h.interactions.create(
      InteractionInput(moment: at(11, 9), participantIds: const {}),
    );
    expect(empty.failure(), isA<ValidationFailure>());
  });

  test('all or nothing: a bad mood tag saves nothing', () async {
    final friend = await h.tag(TagKind.role, 'friend');
    final result = await h.interactions.create(
      InteractionInput(
        moment: at(11, 9),
        participantIds: {anna.id},
        moodAfter: MoodAfterInput(score: Score(5), tagIds: {friend.id}),
      ),
    );
    expect(result.failure(), isA<ValidationFailure>());
    expect(await h.db.select(h.db.interactions).get(), isEmpty);
    expect(await h.db.select(h.db.moodEntries).get(), isEmpty);
  });

  test('removing the mood after in an edit keeps the mood', () async {
    final saved = (await h.interactions.create(
      InteractionInput(
        moment: at(11, 9),
        participantIds: {anna.id},
        moodAfter: MoodAfterInput(score: Score(4)),
      ),
    )).orThrow();
    final moodId = saved.moodAfter!.id;

    final edited = (await h.interactions.update(
      saved.id,
      InteractionInput(moment: at(11, 9), participantIds: {anna.id, ben.id}),
    )).orThrow();
    expect(edited.moodAfter, isNull);
    expect(edited.participantIds, {anna.id, ben.id});
    final mood = await h.moods.watch(moodId).firstValue();
    expect(mood.interactionId, isNull);
  });

  test('editing the mood after updates the same mood', () async {
    final saved = (await h.interactions.create(
      InteractionInput(
        moment: at(11, 9),
        participantIds: {anna.id},
        moodAfter: MoodAfterInput(score: Score(4)),
      ),
    )).orThrow();
    final edited = (await h.interactions.update(
      saved.id,
      InteractionInput(
        moment: at(11, 10),
        participantIds: {anna.id},
        moodAfter: MoodAfterInput(score: Score(8)),
      ),
    )).orThrow();
    expect(edited.moodAfter!.id, saved.moodAfter!.id);
    expect(edited.moodAfter!.score, Score(8));
    expect(edited.moodAfter!.moment, at(11, 10));
  });

  group('a mood logged just before becomes the mood after', () {
    Future<MoodEntry> logged(LocalMoment moment, {Set<String>? tagIds}) async =>
        (await h.moods.create(
          MoodInput(
            moment: moment,
            score: Score(7),
            note: 'Nice evening',
            tagIds: tagIds ?? const {},
          ),
        )).orThrow();

    test('linked at the interaction’s time, saying the same', () async {
      final calm = await h.tag(TagKind.mood, 'calm');
      final mood = await logged(at(11, 18), tagIds: {calm.id});

      final saved = (await h.interactions.create(
        InteractionInput(
          moment: at(11, 19),
          participantIds: {anna.id},
          moodAfter: MoodAfterInput.existing(mood.id),
        ),
      )).orThrow();

      final after = saved.moodAfter!;
      expect(after.id, mood.id);
      expect(after.moment, at(11, 19));
      expect(after.score, Score(7));
      expect(after.note, 'Nice evening');
      expect(after.tags.single.label, 'calm');
      expect(await h.moods.watchAll().firstValue(), hasLength(1));
    });

    test('replaces the one the interaction had, which stays', () async {
      final saved = (await h.interactions.create(
        InteractionInput(
          moment: at(11, 9),
          participantIds: {anna.id},
          moodAfter: MoodAfterInput(score: Score(4)),
        ),
      )).orThrow();
      final mood = await logged(at(11, 10));
      final edited = (await h.interactions.update(
        saved.id,
        InteractionInput(
          moment: at(11, 9),
          participantIds: {anna.id},
          moodAfter: MoodAfterInput.existing(mood.id),
        ),
      )).orThrow();
      expect(edited.moodAfter!.id, mood.id);
      final earlier = await h.moods.watch(saved.moodAfter!.id).firstValue();
      expect(earlier.interactionId, isNull);
    });

    test('not when it is gone or another interaction’s: nothing is '
        'saved', () async {
      final theirs = (await h.interactions.create(
        InteractionInput(
          moment: at(11, 9),
          participantIds: {ben.id},
          moodAfter: MoodAfterInput(score: Score(4)),
        ),
      )).orThrow();
      final gone = await logged(at(11, 10));
      (await h.moods.delete(gone.id)).orThrow();

      Future<Failure> failureOf(String moodId) async =>
          (await h.interactions.create(
            InteractionInput(
              moment: at(11, 11),
              participantIds: {anna.id},
              moodAfter: MoodAfterInput.existing(moodId),
            ),
          )).failure();
      expect(await failureOf(theirs.moodAfter!.id), isA<ValidationFailure>());
      expect(await failureOf(gone.id), isA<NotFoundFailure>());
      final all = await h.interactions.watchAll().firstValue();
      expect(all.single.id, theirs.id);
      expect(all.single.moodAfter!.score, Score(4));
    });
  });

  test('delete keeps the mood after, unlinked', () async {
    final saved = (await h.interactions.create(
      InteractionInput(
        moment: at(11, 9),
        participantIds: {anna.id},
        moodAfter: MoodAfterInput(score: Score(4)),
      ),
    )).orThrow();

    (await h.interactions.delete(saved.id)).orThrow();

    expect(
      (await h.interactions.watch(saved.id).first).failure(),
      isA<NotFoundFailure>(),
    );
    final mood = await h.moods.watch(saved.moodAfter!.id).firstValue();
    expect(mood.interactionId, isNull);
  });

  test('per person, newest first; last contact per person', () async {
    await h.interactions.create(
      InteractionInput(moment: at(1, 9), participantIds: {anna.id, ben.id}),
    );
    final latest = LocalMoment.fromLocal(
      DateTime(2026, 12, 10, 20),
      const Duration(hours: 8),
    );
    await h.interactions.create(
      InteractionInput(moment: latest, participantIds: {anna.id}),
    );

    final forAnna = await h.interactions.watchForPerson(anna.id).firstValue();
    expect(forAnna.map((i) => i.moment.date.day), [10, 1]);

    final last = await h.interactions.watchLastContacts().firstValue();
    expect(last[anna.id], latest, reason: 'with its own offset');
    expect(last[ben.id], at(1, 9));
    expect(last, hasLength(2));
  });

  test('recent ratings: newest first, unrated skipped, capped', () async {
    for (final (day, rating) in [(1, 3), (2, null), (3, 5), (4, 8), (5, 9)]) {
      await h.interactions.create(
        InteractionInput(
          moment: at(day, 9),
          participantIds: {anna.id},
          rating: rating == null ? null : Score(rating),
        ),
      );
    }
    await h.interactions.create(
      InteractionInput(moment: at(6, 9), participantIds: {ben.id}),
    );

    final ratings = await h.interactions.watchRecentRatings().firstValue();
    expect(ratings[anna.id], [Score(9), Score(8), Score(5)]);
    expect(ratings.containsKey(ben.id), isFalse, reason: 'never rated');
  });

  test('archived people can still take part', () async {
    (await h.people.archive(ben.id)).orThrow();
    final saved = await h.interactions.create(
      InteractionInput(moment: at(11, 9), participantIds: {ben.id}),
    );
    expect(saved.isRight(), isTrue);
    expect((await h.people.watch(ben.id).firstValue()).isArchived, isTrue);
  });
}
