import 'package:auto_route/auto_route.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/people/person_form_holder/person_form_holder_cubit.dart';
import 'package:orbit/application/people/person_performer/person_performer_cubit.dart';
import 'package:orbit/di/locator.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/router/app_router.gr.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/core/ui/layout/readable_width.dart';
import 'package:orbit/presentation/core/ui/widgets/discard_changes_dialog.dart';
import 'package:orbit/presentation/core/ui/widgets/form_section_title.dart';
import 'package:orbit/presentation/core/ui/widgets/page_shortcuts.dart';
import 'package:orbit/presentation/people/utils/person_labels.dart';
import 'package:orbit/presentation/people/widgets/closeness_fields.dart';
import 'package:orbit/presentation/people/widgets/date_draft_field.dart';
import 'package:orbit/presentation/people/widgets/person_tag_fields.dart';
import 'package:orbit_core/orbit_core.dart';

/// Add or edit a person. Only the name is needed (closeness starts at 5);
/// everything else is optional and can come later.
@RoutePage()
class PersonFormScreen extends StatelessWidget implements AutoRouteWrapper {
  const PersonFormScreen({this.person, super.key});

  /// The person to edit; null to add someone new.
  final Person? person;

  @override
  Widget wrappedRoute(BuildContext context) {
    final editing = person;
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) {
            final form = Locator.personFormHolderCubit;
            editing == null ? form.startNew() : form.startEdit(editing);
            return form;
          },
        ),
        BlocProvider(create: (_) => Locator.personPerformerCubit),
        BlocProvider(
          create: (_) =>
              Locator.tagsWatcherCubit..start(PersonInput.allowedTagKinds),
        ),
      ],
      child: this,
    );
  }

  @override
  Widget build(BuildContext context) => const _PersonFormView();
}

/// Stateful for the text fields' controllers, which keep the cursor where
/// it is while the cubit holds the values.
class _PersonFormView extends StatefulWidget {
  const _PersonFormView();

  @override
  State<_PersonFormView> createState() => _PersonFormViewState();
}

class _PersonFormViewState extends State<_PersonFormView> {
  late final PersonFormHolderCubit _form = context.read();
  late final _name = TextEditingController(text: _form.state.name);
  late final _howWeMet = TextEditingController(text: _form.state.howWeMet);
  late final _notes = TextEditingController(text: _form.state.notes);

  /// Set once the user saved or chose to discard: from then on the form may
  /// close without asking again.
  bool _mayLeave = false;

  @override
  void dispose() {
    _name.dispose();
    _howWeMet.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _leave() async {
    if (_form.hasChanges && !await showDiscardChangesDialog(context)) return;
    _closeWith(null);
  }

  void _onSaved(Person person) {
    if (_form.state.isEditing) {
      _closeWith(person);
    } else {
      setState(() => _mayLeave = true);
      // A new person: their page takes the form's place.
      context.router.replace(PersonRoute(personId: person.id));
    }
  }

  /// Lifts the "Discard changes?" guard, then closes after the rebuild (the
  /// guard would otherwise stop this pop too).
  void _closeWith(Person? person) {
    if (!mounted) return;
    setState(() => _mayLeave = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).pop(person);
    });
  }

  @override
  Widget build(BuildContext context) {
    final form = context.watch<PersonFormHolderCubit>().state;
    final performer = context.watch<PersonPerformerCubit>().state;
    final isBusy = performer.maybeWhen(
      inProgress: () => true,
      orElse: () => false,
    );
    final error = performer.whenOrNull(failure: (message) => message);
    final today = LocalMoment.now(Locator.clock).date;

    return BlocListener<PersonPerformerCubit, PersonPerformerState>(
      listener: (context, state) => state.whenOrNull<void>(saved: _onSaved),
      child: PopScope(
        // Leaving with edits asks first; see _leave.
        canPop: _mayLeave || !_form.hasChanges,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _leave();
        },
        child: PageShortcuts(
          // Ctrl+S saves, like the Save button (D039).
          shortcuts: {
            const SingleActivator(LogicalKeyboardKey.keyS, control: true): () {
              if (form.canSave && !isBusy) {
                context.read<PersonPerformerCubit>().save(_form.state);
              }
            },
          },
          child: Scaffold(
            appBar: AppBar(
              leading: IconButton(
                tooltip: 'Close',
                icon: const Icon(Icons.close),
                onPressed: _leave,
              ),
              title: Text(form.isEditing ? 'Edit person' : 'New person'),
              actions: [
                TextButton(
                  onPressed: form.canSave && !isBusy
                      // The form as it is now, not as of the last rebuild:
                      // text typed just before tapping counts.
                      ? () => context.read<PersonPerformerCubit>().save(
                          _form.state,
                        )
                      : null,
                  child: const Text('Save'),
                ),
                const SizedBox(width: OrbitSpacing.sm),
              ],
            ),
            body: ListView(
              padding: const EdgeInsets.fromLTRB(
                OrbitSpacing.screen,
                OrbitSpacing.sm,
                OrbitSpacing.screen,
                OrbitSpacing.xxxl,
              ).readable(context),
              children: [
                if (error != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: OrbitSpacing.md),
                    child: Text(
                      error,
                      style: context.text.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                TextField(
                  controller: _name,
                  autofocus: !form.isEditing,
                  textCapitalization: TextCapitalization.words,
                  maxLength: PersonFormHolderCubit.nameMaxLength,
                  onChanged: _form.setName,
                  decoration: InputDecoration(
                    labelText: 'Name',
                    counterText: '',
                    helperText: form.hasSameNameAsSomeone
                        ? 'You already have someone called ${form.name.trim()}'
                        : null,
                  ),
                ),
                const SizedBox(height: OrbitSpacing.xl),
                const ClosenessFields(),
                const FormSectionTitle('Who they are to you'),
                // Each group is an island on the map (vault: D048).
                const PersonTagField(
                  kind: TagKind.group,
                  title: 'Groups',
                  addLabel: 'Add group',
                  hint: 'LLL, work, book club…',
                ),
                const SizedBox(height: OrbitSpacing.lg),
                const PersonTagField(
                  kind: TagKind.role,
                  title: 'Roles',
                  addLabel: 'Add role',
                  hint: 'Friend, family, colleague…',
                ),
                const SizedBox(height: OrbitSpacing.lg),
                const PersonTagField(
                  kind: TagKind.feeling,
                  title: 'How you feel about them',
                  addLabel: 'Add feeling',
                  hint: 'Love, admire, trust…',
                ),
                const FormSectionTitle('Character'),
                const PersonTagField(
                  kind: TagKind.trait,
                  title: 'Traits',
                  addLabel: 'Add trait',
                  hint: 'Kind, direct, curious…',
                ),
                const SizedBox(height: OrbitSpacing.lg),
                const PersonTagField(
                  kind: TagKind.habit,
                  title: 'Habits',
                  addLabel: 'Add habit',
                  hint: 'Early riser, always late…',
                ),
                const SizedBox(height: OrbitSpacing.lg),
                TextField(
                  controller: _notes,
                  minLines: 2,
                  maxLines: 6,
                  maxLength: PersonFormHolderCubit.notesMaxLength,
                  textCapitalization: TextCapitalization.sentences,
                  onChanged: _form.setNotes,
                  decoration: const InputDecoration(
                    labelText: 'Notes',
                    alignLabelWithHint: true,
                    counterText: '',
                  ),
                ),
                const FormSectionTitle('Your history'),
                DateDraftField(
                  label: 'Birthday',
                  draft: form.birthday,
                  error: form.birthdayError,
                  preview: form.birthdayError == null && !form.birthday.isEmpty
                      ? PersonLabels.birthday(
                          form.birthday.toPartialDate(),
                          today,
                        )
                      : null,
                  onChanged: _form.setBirthday,
                ),
                const SizedBox(height: OrbitSpacing.lg),
                DateDraftField(
                  label: 'When you met',
                  draft: form.metDate,
                  error: form.metDateError,
                  preview: form.metDateError == null && !form.metDate.isEmpty
                      ? PersonLabels.metDate(
                          form.metDate.toPartialDate(),
                          today,
                        )
                      : null,
                  onChanged: _form.setMetDate,
                ),
                const SizedBox(height: OrbitSpacing.lg),
                TextField(
                  controller: _howWeMet,
                  minLines: 2,
                  maxLines: 5,
                  maxLength: PersonFormHolderCubit.howWeMetMaxLength,
                  textCapitalization: TextCapitalization.sentences,
                  onChanged: _form.setHowWeMet,
                  decoration: const InputDecoration(
                    labelText: 'How you met',
                    alignLabelWithHint: true,
                    counterText: '',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
