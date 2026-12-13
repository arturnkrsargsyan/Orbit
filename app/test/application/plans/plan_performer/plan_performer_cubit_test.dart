import 'package:flutter_test/flutter_test.dart';
import 'package:orbit/application/plans/plan_form_holder/plan_form_holder_cubit.dart';
import 'package:orbit/application/plans/plan_performer/plan_performer_cubit.dart';
import 'package:orbit_core/orbit_core.dart';
import 'package:orbit_core/testing.dart';

void main() {
  late FakePlanRepository plans;
  late PlanPerformerCubit cubit;

  setUp(() {
    plans = FakePlanRepository();
    cubit = PlanPerformerCubit(plans);
  });
  tearDown(() => cubit.close());

  const form = PlanFormHolderState(title: 'Dinner', personIds: {'ani'});

  Plan? saved() => cubit.state.whenOrNull(
    saved: (plan) => plan,
    statusChanged: (plan) => plan,
  );

  test('saves new plans and edits', () async {
    await cubit.save(form);
    final plan = saved()!;
    expect(plans.plans.single.title, 'Dinner');

    await cubit.save(form.copyWith(editingId: plan.id, title: 'Lunch'));
    expect(plans.plans.single.title, 'Lunch');
  });

  test('done, linked, moved and deleted', () async {
    await cubit.save(form);
    final plan = saved()!;

    await cubit.setStatus(plan, PlanStatus.done);
    expect(saved()!.endedAt, isNotNull);

    await cubit.linkInteraction(saved()!, 'talk');
    expect(plans.plans.single.interactionId, 'talk');

    await cubit.move(plans.plans.single, PlanWhen.inYear(2027));
    expect(plans.plans.single.when, PlanWhen.inYear(2027));

    await cubit.delete(plans.plans.single);
    expect(plans.plans, isEmpty);
    expect(cubit.state, const PlanPerformerState.deleted());
  });

  test('a failure says so', () async {
    plans.failNextWrite = const UnexpectedFailure('disk');
    await cubit.save(form);
    expect(
      cubit.state,
      const PlanPerformerState.failure(
        message: 'Couldn’t save. Please try again.',
      ),
    );
  });
}
