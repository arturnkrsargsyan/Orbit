import 'package:flutter_test/flutter_test.dart';
import 'package:orbit/application/interactions/interaction_form_holder/interaction_form_holder_cubit.dart';
import 'package:orbit_core/orbit_core.dart';
import 'package:orbit_core/testing.dart';

void main() {
  const offset = Duration(hours: 4);
  // 15:30 on 12 December 2026 at UTC+4.
  final clock = FakeClock(
    nowUtc: DateTime.utc(2026, 12, 12, 11, 30),
    utcOffset: offset,
  );
  late FakeTagRepository tags;
  late FakePersonRepository people;
  late FakeMoodRepository moods;
  late InteractionFormHolderCubit cubit;

  setUp(() {
    tags = FakeTagRepository();
    people = FakePersonRepository(tags: tags, clock: clock);
    moods = FakeMoodRepository(tags: tags);
    cubit = InteractionFormHolderCubit(people, tags, moods, clock);
  });

  tearDown(() => cubit.close());

  test('only "who" is needed; in person by default', () {
    cubit.startNew();
    expect(cubit.state.canSave, isFalse);
    expect(cubit.state.toInput(), isNull);
    expect(cubit.state.type, InteractionType.inPerson);

    cubit.togglePerson('ani');
    final input = cubit.state.toInput()!;
    expect(input.participantIds, {'ani'});
    expect(input.rating, isNull);
    expect(input.wentWell, isNull);
    expect(input.moodAfter, isNull);
  });

  test('from a person page they are picked; on a past day it starts there', () {
    cubit.startNew(personId: 'ani', day: LocalDate(2026, 12, 10));
    expect(cubit.state.participantIds, {'ani'});
    expect(cubit.state.moment.date, LocalDate(2026, 12, 10));
    expect(cubit.state.moment.wallTime.hour, 15);
    expect(cubit.hasChanges, isFalse);
  });

  test('tapping the picked rating again clears it', () {
    cubit
      ..startNew()
      ..setRating(Score(7));
    expect(cubit.state.rating, Score(7));
    cubit.setRating(Score(7));
    expect(cubit.state.rating, isNull);
  });

  test('the mood after is a number; tapping it again clears it', () {
    cubit
      ..startNew()
      ..togglePerson('ani')
      ..setMoodScore(Score(8));
    expect(cubit.state.toInput()!.moodAfter, MoodAfterInput(score: Score(8)));

    cubit.setMoodScore(Score(8));
    expect(cubit.state.toInput()!.moodAfter, isNull);
  });

  test('asks how you feel now only on today', () {
    cubit.startNew();
    expect(cubit.state.asksAboutNow, isTrue);
    cubit.setWallTime(DateTime(2026, 12, 12, 9));
    expect(cubit.state.asksAboutNow, isTrue, reason: 'earlier today');
    cubit.setWallTime(DateTime(2026, 12, 11, 9));
    expect(cubit.state.asksAboutNow, isFalse);
    cubit.startNew(day: LocalDate(2026, 12, 10));
    expect(cubit.state.asksAboutNow, isFalse);
  });

  group('a mood logged just before', () {
    /// Logged this many minutes before now, 15:30.
    Future<MoodEntry> logged(int minutesAgo, {int score = 7}) async =>
        (await moods.create(
          MoodInput(
            moment: LocalMoment(
              utc: clock.nowUtc().subtract(Duration(minutes: minutesAgo)),
              offset: offset,
            ),
            score: Score(score),
            note: 'Tea',
          ),
        )).getOrElse((f) => throw StateError('$f'));

    Future<void> start({LocalDate? day}) async {
      cubit
        ..startNew(day: day)
        ..togglePerson('ani');
      await Future<void>.delayed(Duration.zero);
    }

    test('is offered, and used instead of a second mood', () async {
      await logged(40, score: 5);
      final mood = await logged(20);
      await start();
      expect(cubit.state.offersRecentMood, isTrue);
      expect(cubit.state.recentMood?.id, mood.id, reason: 'the newest');
      expect(cubit.state.toInput()!.moodAfter, isNull, reason: 'only offered');

      cubit.useRecentMood();
      expect(cubit.state.offersRecentMood, isFalse);
      expect(cubit.state.shownMoodScore, Score(7));
      expect(
        cubit.state.toInput()!.moodAfter,
        MoodAfterInput.existing(mood.id),
      );
    });

    test('finding it is not a change of yours', () async {
      await logged(20);
      cubit.startNew();
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state.offersRecentMood, isTrue);
      expect(cubit.hasChanges, isFalse);
    });

    test('another number is a new mood; the same one lets go', () async {
      await logged(20);
      await start();
      cubit
        ..useRecentMood()
        ..setMoodScore(Score(8));
      expect(cubit.state.toInput()!.moodAfter, MoodAfterInput(score: Score(8)));
      cubit
        ..setMoodScore(Score(8))
        ..useRecentMood()
        ..setMoodScore(Score(7));
      expect(cubit.state.toInput()!.moodAfter, isNull);
      expect(cubit.state.offersRecentMood, isTrue, reason: 'offered again');
    });

    test('60 minutes is the limit', () async {
      await logged(61);
      await start();
      expect(cubit.state.offersRecentMood, isFalse);
      await logged(60);
      await start();
      expect(cubit.state.offersRecentMood, isTrue);
    });

    test('not at another time, on a past day, or when it is another '
        'interaction’s', () async {
      final mood = await logged(20);
      await start();
      cubit.setWallTime(DateTime(2026, 12, 12, 9));
      expect(cubit.state.offersRecentMood, isFalse);

      await start(day: LocalDate(2026, 12, 11));
      expect(cubit.state.offersRecentMood, isFalse);

      moods.link(mood.id, 'other', mood.moment);
      await start();
      expect(cubit.state.offersRecentMood, isFalse);
    });
  });

  test('editing fills everything in, mood after included', () async {
    final calm = (await tags.findOrCreate(
      TagKind.mood,
      'calm',
    )).getOrElse((f) => throw StateError('$f'));
    final work = (await tags.findOrCreate(
      TagKind.interaction,
      'work',
    )).getOrElse((f) => throw StateError('$f'));
    final moment = LocalMoment.now(clock);
    cubit.startEdit(
      Interaction(
        id: 'i1',
        moment: moment,
        type: InteractionType.call,
        participantIds: const {'ani', 'ben'},
        rating: Score(6),
        doDifferently: 'Listen more',
        tags: [work],
        moodAfter: MoodEntry(
          id: 'm1',
          moment: moment,
          score: Score(7),
          note: 'Lighter',
          tags: [calm],
        ),
      ),
    );
    expect(cubit.state.isEditing, isTrue);
    expect(cubit.state.type, InteractionType.call);
    expect(cubit.state.tagIds, {work.id});
    expect(cubit.state.shownMoodScore, Score(7));
    expect(cubit.state.hasMoreDetails, isTrue);
    expect(cubit.hasSavedMood, isTrue);
    expect(cubit.hasChanges, isFalse);

    // The form shows only the number; the rest of the mood must survive.
    cubit.setMoodScore(Score(8));
    expect(
      cubit.state.toInput()!.moodAfter,
      MoodAfterInput(score: Score(8), note: 'Lighter', tagIds: {calm.id}),
    );

    // Edited, then deleted, in its own sheet: stored already.
    final saved = cubit.state.savedMood!;
    cubit.savedMoodChanged(saved.copyWith(note: 'Calmer', tags: []));
    expect(cubit.hasChanges, isFalse);
    expect(
      cubit.state.toInput()!.moodAfter,
      MoodAfterInput(score: Score(7), note: 'Calmer'),
    );
    cubit.savedMoodChanged(null);
    expect(cubit.state.toInput()!.moodAfter, isNull);
    expect(cubit.hasSavedMood, isFalse);
    expect(cubit.hasChanges, isFalse);

    cubit.setDoDifferently('Listen more, talk less');
    expect(cubit.hasChanges, isTrue);
  });

  test(
    'someone new is added with their name, closeness 5, and picked',
    () async {
      cubit.startNew();
      expect(await cubit.addPerson('Maya'), isTrue);
      final maya = people.people.single;
      expect(maya.name, 'Maya');
      expect(maya.closeness, Score(5));
      expect(cubit.state.participantIds, {maya.id});
    },
  );

  test('tags are created with their kind and picked', () async {
    cubit.startNew();
    await cubit.addTag(TagKind.mistake, 'Interrupted');
    final mistake = tags.tags.firstWhere((t) => t.kind == TagKind.mistake);
    expect(cubit.state.tagIds, {mistake.id});
    expect(await cubit.addTag(TagKind.mistake, '   '), isFalse);
  });

  test('a future time is refused; long text is cut', () {
    cubit.startNew();
    expect(cubit.setWallTime(DateTime(2026, 12, 12, 18)), isFalse);
    expect(cubit.setWallTime(DateTime(2026, 12, 12, 9)), isTrue);
    expect(cubit.state.moment.wallTime.hour, 9);

    cubit.setDoDifferently('x' * 1000);
    expect(
      cubit.state.doDifferently.length,
      InteractionFormHolderCubit.textMaxLength,
    );
  });
}
