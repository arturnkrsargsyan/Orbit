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
  late InteractionFormHolderCubit cubit;

  setUp(() {
    tags = FakeTagRepository();
    people = FakePersonRepository(tags: tags, clock: clock);
    cubit = InteractionFormHolderCubit(people, tags, clock);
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

  test('a mood after is saved only once it has a score', () {
    cubit
      ..startNew()
      ..togglePerson('ani')
      ..showMoodAfter()
      ..setMoodNote('  lighter  ');
    expect(cubit.state.toInput()!.moodAfter, isNull);

    cubit.setMoodScore(Score(8));
    final moodAfter = cubit.state.toInput()!.moodAfter!;
    expect(moodAfter.score, Score(8));
    expect(moodAfter.note, 'lighter');

    cubit.removeMoodAfter();
    expect(cubit.state.showsMoodAfter, isFalse);
    expect(cubit.state.moodNote, isEmpty);
    expect(cubit.state.toInput()!.moodAfter, isNull);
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
          tags: [calm],
        ),
      ),
    );
    expect(cubit.state.isEditing, isTrue);
    expect(cubit.state.type, InteractionType.call);
    expect(cubit.state.tagIds, {work.id});
    expect(cubit.state.showsMoodAfter, isTrue);
    expect(cubit.state.moodScore, Score(7));
    expect(cubit.state.moodTagIds, {calm.id});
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
    await cubit.addMoodTag('relieved');
    final mistake = tags.tags.firstWhere((t) => t.kind == TagKind.mistake);
    final mood = tags.tags.firstWhere((t) => t.kind == TagKind.mood);
    expect(cubit.state.tagIds, {mistake.id});
    expect(cubit.state.moodTagIds, {mood.id});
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
