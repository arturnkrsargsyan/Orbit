import 'package:flutter_test/flutter_test.dart';
import 'package:orbit/application/moods/mood_form_holder/mood_form_holder_cubit.dart';
import 'package:orbit_core/orbit_core.dart';
import 'package:orbit_core/testing.dart';

void main() {
  const offset = Duration(hours: 4);
  late FakeClock clock;
  late FakeTagRepository tags;
  late MoodFormHolderCubit cubit;

  setUp(() {
    // 15:30 on 12 December at UTC+4.
    clock = FakeClock(
      nowUtc: DateTime.utc(2026, 12, 12, 11, 30),
      utcOffset: offset,
    );
    tags = FakeTagRepository();
    cubit = MoodFormHolderCubit(tags, clock);
  });

  tearDown(() => cubit.close());

  test('a new mood starts now, with the picked score', () {
    cubit.startNew(score: Score(7));
    expect(cubit.state.score, Score(7));
    expect(cubit.state.moment, LocalMoment.now(clock));
    expect(cubit.state.isEditing, isFalse);
    expect(cubit.state.canSave, isTrue);
  });

  test('a new mood on a past day keeps the time of day', () {
    cubit.startNew(day: LocalDate(2026, 12, 9));
    final wall = cubit.state.moment.wallTime;
    expect(cubit.state.moment.date, LocalDate(2026, 12, 9));
    expect((wall.hour, wall.minute), (15, 30));
    expect(cubit.state.moment.offset, offset);
    expect(cubit.state.canSave, isFalse);
  });

  test('editing fills in the mood', () {
    final entry = MoodEntry(
      id: 'm1',
      moment: LocalMoment.now(clock),
      score: Score(4),
      note: 'tired',
      tags: const [Tag(id: 't1', kind: TagKind.mood, label: 'tired')],
    );
    cubit.startEdit(entry);
    expect(cubit.state.editingId, 'm1');
    expect(cubit.state.tagIds, {'t1'});
    expect(cubit.state.note, 'tired');
    expect(cubit.state.toInput()!.score, Score(4));
  });

  test('tags toggle on and off', () {
    cubit
      ..toggleTag('a')
      ..toggleTag('b')
      ..toggleTag('a');
    expect(cubit.state.tagIds, {'b'});
  });

  test('the note is capped at 800 characters', () {
    cubit.setNote('x' * 900);
    expect(cubit.state.note.length, MoodFormHolderCubit.noteMaxLength);
  });

  test('any past time is accepted, a future one refused', () {
    cubit.startNew(score: Score(5));
    expect(cubit.setWallTime(DateTime(2026, 12, 12, 9, 15)), isTrue);
    expect(cubit.state.moment.wallTime.hour, 9);

    expect(cubit.setWallTime(DateTime(2025, 3, 1, 23)), isTrue);
    expect(cubit.state.moment.date, LocalDate(2025, 3, 1));

    expect(cubit.setWallTime(DateTime(2026, 12, 12, 15, 31)), isFalse);
    expect(cubit.state.moment.date, LocalDate(2025, 3, 1));
  });

  test('a time is read in the mood’s own offset', () {
    final manila = LocalMoment.fromLocal(
      DateTime(2026, 12, 10, 20),
      const Duration(hours: 8),
    );
    cubit.startEdit(MoodEntry(id: 'm1', moment: manila, score: Score(6)));
    cubit.setWallTime(DateTime(2026, 12, 10, 21));
    expect(cubit.state.moment.offset, const Duration(hours: 8));
    expect(cubit.state.moment.wallTime.hour, 21);
  });

  test('adding a tag creates it once and selects it', () async {
    expect(await cubit.addTag('  Tired '), isTrue);
    expect(await cubit.addTag('tired'), isTrue);
    expect(tags.tags.single.label, 'Tired');
    expect(cubit.state.tagIds, {tags.tags.single.id});
    expect(await cubit.addTag('   '), isFalse);
  });
}
