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

  PlanInput dinner({Set<String>? people, String title = ' Dinner '}) =>
      PlanInput(
        title: title,
        note: '  ',
        personIds: people ?? {anna.id, ben.id},
        when: PlanWhen.inMonth(2027, 3),
      );

  test('a plan is saved with its people and shows for each of them', () async {
    final plan = (await h.plans.create(dinner())).orThrow();
    expect(plan.title, 'Dinner');
    expect(plan.note, isNull);
    expect(plan.status, PlanStatus.open);
    expect(plan.when, PlanWhen.inMonth(2027, 3));
    expect(plan.personIds, {anna.id, ben.id});

    expect(await h.plans.watchForPerson(anna.id).firstValue(), [plan]);
    expect(await h.plans.watchOpen().firstValue(), [plan]);

    final edited = (await h.plans.update(
      plan.id,
      dinner(people: {anna.id}).copyWith(when: PlanWhen.someday),
    )).orThrow();
    expect(edited.personIds, {anna.id});
    expect(edited.when, PlanWhen.someday);
    expect(await h.plans.watchForPerson(ben.id).firstValue(), isEmpty);
  });

  test('needs a title and someone known', () async {
    for (final input in [
      dinner(title: '  '),
      dinner(people: {}),
      dinner(people: {'nobody'}),
    ]) {
      expect((await h.plans.create(input)).failure(), isA<ValidationFailure>());
    }
  });

  test('ending and reopening; only a done plan keeps its interaction, '
      'and a deleted interaction drops the link', () async {
    final plan = (await h.plans.create(dinner())).orThrow();
    final interaction = (await h.interactions.create(
      InteractionInput(
        moment: LocalMoment.now(h.clock),
        participantIds: {anna.id},
      ),
    )).orThrow();

    expect(
      (await h.plans.linkInteraction(plan.id, interaction.id)).failure(),
      isA<ValidationFailure>(),
      reason: 'still open',
    );

    final done = (await h.plans.setStatus(plan.id, PlanStatus.done)).orThrow();
    expect(done.endedAt, isNotNull);
    expect(await h.plans.watchOpen().firstValue(), isEmpty);

    final linked = (await h.plans.linkInteraction(
      plan.id,
      interaction.id,
    )).orThrow();
    expect(linked.interactionId, interaction.id);
    expect(
      (await h.plans.watchForInteraction(interaction.id).firstValue())?.id,
      plan.id,
    );

    (await h.interactions.delete(interaction.id)).orThrow();
    final afterDelete = await h.plans.watchForPerson(anna.id).firstValue();
    expect(afterDelete.single.interactionId, isNull);
    expect(afterDelete.single.status, PlanStatus.done);

    final reopened = (await h.plans.setStatus(
      plan.id,
      PlanStatus.open,
    )).orThrow();
    expect(reopened.endedAt, isNull);

    final letGo = (await h.plans.setStatus(
      plan.id,
      PlanStatus.didntHappen,
    )).orThrow();
    expect(letGo.status, PlanStatus.didntHappen);
    expect(await h.plans.watchForPerson(anna.id).firstValue(), [letGo]);
  });

  test('delete removes it for everyone', () async {
    final plan = (await h.plans.create(dinner())).orThrow();
    (await h.plans.delete(plan.id)).orThrow();
    expect(await h.plans.watchForPerson(anna.id).firstValue(), isEmpty);
    expect((await h.plans.delete(plan.id)).failure(), isA<NotFoundFailure>());
  });

  test('clear all empties the journal and keeps settings', () async {
    await h.plans.create(dinner());
    await h.db.customStatement(
      "INSERT INTO settings (key, value) VALUES ('theme', 'dark')",
    );

    (await h.reset.clearAll()).orThrow();

    expect(await h.people.watchAll().firstValue(), isEmpty);
    expect(await h.plans.watchOpen().firstValue(), isEmpty);
    final settings = await h.db
        .customSelect('SELECT COUNT(*) AS n FROM settings')
        .getSingle();
    expect(settings.read<int>('n'), 1);
  });
}
