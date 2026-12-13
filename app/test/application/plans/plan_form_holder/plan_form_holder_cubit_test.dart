import 'package:flutter_test/flutter_test.dart';
import 'package:orbit/application/plans/plan_form_holder/plan_form_holder_cubit.dart';
import 'package:orbit_core/orbit_core.dart';
import 'package:orbit_core/testing.dart';

void main() {
  // 12 December 2026.
  final clock = FakeClock(nowUtc: DateTime.utc(2026, 12, 12, 12));
  late FakePersonRepository people;
  late PlanFormHolderCubit cubit;

  setUp(() {
    people = FakePersonRepository(tags: FakeTagRepository(), clock: clock);
    cubit = PlanFormHolderCubit(people, clock);
  });
  tearDown(() => cubit.close());

  Plan plan(PlanWhen when) => Plan(
    id: 'p',
    title: 'Dinner',
    when: when,
    status: PlanStatus.open,
    personIds: const {'ani'},
    createdAt: DateTime.utc(2026),
  );

  test('needs a title and someone; changes are noticed', () {
    cubit.startNew(personId: 'ani');
    expect(cubit.state.canSave, isFalse);
    expect(cubit.hasChanges, isFalse);

    cubit.setTitle('  Dinner ');
    expect(cubit.state.canSave, isTrue);
    expect(cubit.state.toInput().title, 'Dinner');
    expect(cubit.hasChanges, isTrue);

    cubit.togglePerson('ani');
    expect(cubit.state.canSave, isFalse);
  });

  test('switching the kind of time keeps what fits and starts at now', () {
    cubit.startNew();
    cubit.setKind(PlanWhenKind.month);
    expect(cubit.state.when, PlanWhen.inMonth(2026, 12));

    cubit.setWhen(PlanWhen.inMonth(2027, 3));
    cubit.setKind(PlanWhenKind.day);
    expect(cubit.state.when, PlanWhen.onDay(LocalDate(2027, 3, 1)));

    cubit.setWhen(PlanWhen.onDay(LocalDate(2027, 3, 14)));
    cubit.setKind(PlanWhenKind.year);
    expect(cubit.state.when, PlanWhen.inYear(2027));

    cubit.setKind(PlanWhenKind.someday);
    expect(cubit.state.when, PlanWhen.someday);
    cubit.setKind(PlanWhenKind.day);
    expect(cubit.state.when, PlanWhen.onDay(LocalDate(2026, 12, 12)));
  });

  test('moving a passed plan starts from now; a future one stays', () {
    cubit.startMove(plan(PlanWhen.inMonth(2026, 10)));
    expect(cubit.state.when, PlanWhen.inMonth(2026, 12));

    cubit.startMove(plan(PlanWhen.onDay(LocalDate(2026, 12, 1))));
    expect(cubit.state.when, PlanWhen.onDay(LocalDate(2026, 12, 12)));

    cubit.startMove(plan(PlanWhen.inYear(2027)));
    expect(cubit.state.when, PlanWhen.inYear(2027));
  });

  test('someone new is added and picked', () async {
    cubit.startNew();
    expect(await cubit.addPerson('Zara'), isTrue);
    final zara = people.people.single;
    expect(zara.name, 'Zara');
    expect(cubit.state.personIds, {zara.id});
  });
}
