import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/interactions/people_picker_watcher/people_picker_watcher_cubit.dart';
import 'package:orbit/application/plans/plan_form_holder/plan_form_holder_cubit.dart';
import 'package:orbit/application/plans/plan_performer/plan_performer_cubit.dart';
import 'package:orbit/di/locator.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/core/ui/utils/soft_counter.dart';
import 'package:orbit/presentation/plans/widgets/plan_people_picker.dart';
import 'package:orbit/presentation/plans/widgets/plan_when_picker.dart';
import 'package:orbit_core/orbit_core.dart';

/// Adds a plan, or edits [plan]: what, with whom, when, and a note for
/// yourself (vault: Plans). A sheet, since a plan is a line or two.
///
/// [personId] is picked from the start (from their page or a birthday);
/// [when] too (a birthday's "Plan something").
Future<void> showPlanSheet(
  BuildContext context, {
  Plan? plan,
  String? personId,
  PlanWhen when = PlanWhen.someday,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  builder: (_) => MultiBlocProvider(
    providers: [
      BlocProvider(
        create: (_) {
          final form = Locator.planFormHolderCubit;
          plan == null
              ? form.startNew(personId: personId, when: when)
              : form.startEdit(plan);
          return form;
        },
      ),
      BlocProvider(create: (_) => Locator.planPerformerCubit),
      BlocProvider(
        lazy: false,
        create: (_) => Locator.peoplePickerWatcherCubit..start(),
      ),
    ],
    child: const _PlanSheet(),
  ),
);

/// Stateful for the title and note controllers, which keep the cursor
/// where it is while the cubit holds the values.
class _PlanSheet extends StatefulWidget {
  const _PlanSheet();

  @override
  State<_PlanSheet> createState() => _PlanSheetState();
}

class _PlanSheetState extends State<_PlanSheet> {
  late final PlanFormHolderCubit _form = context.read();
  late final _title = TextEditingController(text: _form.state.title);
  late final _note = TextEditingController(text: _form.state.note);

  @override
  void dispose() {
    _title.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final form = context.watch<PlanFormHolderCubit>().state;
    final people = context.select<PeoplePickerWatcherCubit, List<Person>>(
      (cubit) => cubit.state.people,
    );
    final performer = context.watch<PlanPerformerCubit>().state;
    final isBusy = performer.maybeWhen(
      inProgress: () => true,
      orElse: () => false,
    );
    final error = performer.whenOrNull(failure: (message) => message);
    final today = LocalMoment.now(Locator.clock).date;
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final labelStyle = context.text.labelLarge?.copyWith(
      color: context.colors.textSecondary,
    );

    return BlocListener<PlanPerformerCubit, PlanPerformerState>(
      listener: (context, state) =>
          state.whenOrNull<void>(saved: (_) => Navigator.of(context).pop()),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          OrbitSpacing.screen,
          0,
          OrbitSpacing.screen,
          OrbitSpacing.screen + keyboard,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                form.isEditing ? 'Edit plan' : 'New plan',
                style: context.text.titleLarge,
              ),
              const SizedBox(height: OrbitSpacing.lg),
              TextField(
                controller: _title,
                autofocus: !form.isEditing,
                maxLength: PlanFormHolderCubit.titleMaxLength,
                buildCounter: softCounter,
                textCapitalization: TextCapitalization.sentences,
                onChanged: _form.setTitle,
                decoration: const InputDecoration(
                  labelText: 'What',
                  hintText: 'Dinner, a surprise, call about the trip…',
                ),
              ),
              const SizedBox(height: OrbitSpacing.md),
              Text('With', style: labelStyle),
              const SizedBox(height: OrbitSpacing.sm),
              const PlanPeoplePicker(),
              const SizedBox(height: OrbitSpacing.lg),
              Text('When', style: labelStyle),
              const SizedBox(height: OrbitSpacing.sm),
              PlanWhenPicker(
                when: form.when,
                today: today,
                onKind: _form.setKind,
                onChanged: _form.setWhen,
                birthdays: [
                  for (final person in people)
                    if (form.personIds.contains(person.id) &&
                        person.birthday.nextAnniversary(today) != null)
                      person,
                ],
              ),
              const SizedBox(height: OrbitSpacing.lg),
              TextField(
                controller: _note,
                minLines: 1,
                maxLines: 4,
                maxLength: PlanFormHolderCubit.noteMaxLength,
                buildCounter: softCounter,
                textCapitalization: TextCapitalization.sentences,
                onChanged: _form.setNote,
                decoration: const InputDecoration(labelText: 'Note (optional)'),
              ),
              if (error != null) ...[
                const SizedBox(height: OrbitSpacing.sm),
                Text(
                  error,
                  style: context.text.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.error,
                  ),
                ),
              ],
              const SizedBox(height: OrbitSpacing.lg),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: form.canSave && !isBusy
                      ? () =>
                            context.read<PlanPerformerCubit>().save(_form.state)
                      : null,
                  child: const Text('Save plan'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
