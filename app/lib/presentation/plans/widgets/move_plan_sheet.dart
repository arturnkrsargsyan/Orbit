import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/interactions/people_picker_watcher/people_picker_watcher_cubit.dart';
import 'package:orbit/application/plans/plan_form_holder/plan_form_holder_cubit.dart';
import 'package:orbit/di/locator.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/plans/widgets/plan_when_picker.dart';
import 'package:orbit_core/orbit_core.dart';

/// "Move date": just the when of [plan]. Completes with the new time, or
/// null when closed without moving.
Future<PlanWhen?> showMovePlanSheet(BuildContext context, Plan plan) =>
    showModalBottomSheet<PlanWhen>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => MultiBlocProvider(
        providers: [
          BlocProvider(
            create: (_) => Locator.planFormHolderCubit..startMove(plan),
          ),
          BlocProvider(
            lazy: false,
            create: (_) => Locator.peoplePickerWatcherCubit..start(),
          ),
        ],
        child: _MovePlanSheet(title: plan.title),
      ),
    );

class _MovePlanSheet extends StatelessWidget {
  const _MovePlanSheet({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final form = context.watch<PlanFormHolderCubit>();
    final when = form.state.when;
    final people = context.select<PeoplePickerWatcherCubit, List<Person>>(
      (cubit) => cubit.state.people,
    );
    final today = LocalMoment.now(Locator.clock).date;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        OrbitSpacing.screen,
        0,
        OrbitSpacing.screen,
        OrbitSpacing.screen,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Move “$title”', style: context.text.titleLarge),
            const SizedBox(height: OrbitSpacing.lg),
            PlanWhenPicker(
              when: when,
              today: today,
              onKind: form.setKind,
              onChanged: form.setWhen,
              birthdays: [
                for (final person in people)
                  if (form.state.personIds.contains(person.id) &&
                      person.birthday.nextAnniversary(today) != null)
                    person,
              ],
            ),
            const SizedBox(height: OrbitSpacing.lg),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(when),
              child: const Text('Move'),
            ),
          ],
        ),
      ),
    );
  }
}
