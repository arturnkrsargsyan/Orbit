import 'package:auto_route/auto_route.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/interactions/interaction_form_holder/interaction_form_holder_cubit.dart';
import 'package:orbit/application/interactions/interaction_performer/interaction_performer_cubit.dart';
import 'package:orbit/application/plans/interaction_plan_watcher/interaction_plan_watcher_cubit.dart';
import 'package:orbit/application/plans/plan_performer/plan_performer_cubit.dart';
import 'package:orbit/di/locator.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/core/ui/layout/readable_width.dart';
import 'package:orbit/presentation/core/ui/utils/soft_counter.dart';
import 'package:orbit/presentation/core/ui/widgets/discard_changes_dialog.dart';
import 'package:orbit/presentation/core/ui/widgets/form_save_bar.dart';
import 'package:orbit/presentation/core/ui/widgets/moment_chips.dart';
import 'package:orbit/presentation/core/ui/widgets/more_section.dart';
import 'package:orbit/presentation/core/ui/widgets/page_shortcuts.dart';
import 'package:orbit/presentation/core/ui/widgets/score_picker.dart';
import 'package:orbit/presentation/interactions/interaction_form_result.dart';
import 'package:orbit/presentation/interactions/widgets/delete_interaction_dialog.dart';
import 'package:orbit/presentation/interactions/widgets/interaction_tag_field.dart';
import 'package:orbit/presentation/interactions/widgets/interaction_type_picker.dart';
import 'package:orbit/presentation/interactions/widgets/mood_after_field.dart';
import 'package:orbit/presentation/interactions/widgets/participant_picker.dart';
import 'package:orbit/presentation/interactions/widgets/plan_origin.dart';
import 'package:orbit_core/orbit_core.dart';

/// Log or edit an interaction. Built for speed: who, how it went, how you
/// feel, Save. Only "who" is needed, and what's rarely filled in waits
/// under More (vault: Log an interaction, D052).
///
/// Closes with an [InteractionFormResult].
@RoutePage()
class InteractionFormScreen extends StatelessWidget
    implements AutoRouteWrapper {
  const InteractionFormScreen({
    this.interaction,
    this.personId,
    this.day,
    this.plan,
    super.key,
  });

  /// The interaction to edit; null to log a new one.
  final Interaction? interaction;

  /// Picked from the start (logging from a person's page).
  final String? personId;

  /// A past day to log on (from Today's page for that day).
  final LocalDate? day;

  /// The done plan this logs: its people start picked, and saving links
  /// the two (Stage 07 answers).
  final Plan? plan;

  static const Set<TagKind> _tagKinds = {TagKind.mistake, TagKind.interaction};

  @override
  Widget wrappedRoute(BuildContext context) {
    final editing = interaction;
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) {
            final form = Locator.interactionFormHolderCubit;
            editing == null
                ? form.startNew(
                    personId: personId,
                    personIds: plan?.personIds ?? const {},
                    day: day,
                  )
                : form.startEdit(editing);
            return form;
          },
        ),
        BlocProvider(create: (_) => Locator.interactionPerformerCubit),
        BlocProvider(create: (_) => Locator.planPerformerCubit),
        // An edited interaction may have been logged for a plan.
        BlocProvider(
          create: (_) {
            final watcher = Locator.interactionPlanWatcherCubit;
            if (editing != null) watcher.start(editing.id);
            return watcher;
          },
        ),
        // Not lazy: chips and tags should be there when the form appears.
        BlocProvider(
          lazy: false,
          create: (_) => Locator.peoplePickerWatcherCubit..start(),
        ),
        BlocProvider(
          lazy: false,
          create: (_) => Locator.tagsWatcherCubit..start(_tagKinds),
        ),
      ],
      child: this,
    );
  }

  @override
  Widget build(BuildContext context) => _InteractionFormView(plan: plan);
}

/// Stateful for the text fields' controllers, which keep the cursor where
/// it is while the cubit holds the values.
class _InteractionFormView extends StatefulWidget {
  const _InteractionFormView({this.plan});

  final Plan? plan;

  @override
  State<_InteractionFormView> createState() => _InteractionFormViewState();
}

class _InteractionFormViewState extends State<_InteractionFormView> {
  late final InteractionFormHolderCubit _form = context.read();
  late final _wentWell = TextEditingController(text: _form.state.wentWell);
  late final _differently = TextEditingController(
    text: _form.state.doDifferently,
  );

  /// Whether More starts open: only for details that were there already,
  /// not for ones typed since.
  late final bool _opensMore = _form.state.hasMoreDetails;

  /// Set once the user saved, deleted or chose to discard: from then on the
  /// form may close without asking again.
  bool _mayLeave = false;

  @override
  void dispose() {
    _wentWell.dispose();
    _differently.dispose();
    super.dispose();
  }

  Future<void> _leave() async {
    if (_form.hasChanges && !await showDiscardChangesDialog(context)) return;
    _closeWith(null);
  }

  /// Saves the form as it is now, not as of the last rebuild: text typed
  /// just before tapping counts.
  void _save() => context.read<InteractionPerformerCubit>().save(_form.state);

  Future<void> _delete() async {
    final id = _form.state.editingId;
    if (id == null) return;
    final confirmed = await showDeleteInteractionDialog(
      context,
      hasMoodAfter: _form.hasSavedMood,
    );
    if (confirmed && mounted) {
      await context.read<InteractionPerformerCubit>().delete(id);
    }
  }

  /// Lifts the "Discard changes?" guard, then closes after the rebuild (the
  /// guard would otherwise stop this pop too).
  void _closeWith(InteractionFormResult? result) {
    if (!mounted) return;
    setState(() => _mayLeave = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).pop(result);
    });
  }

  /// Saved: links the plan this logs, if any, then closes. A failed link
  /// keeps the interaction; the plan just won't point to it.
  Future<void> _saved(Interaction interaction) async {
    final plan = widget.plan;
    if (plan != null) {
      await context.read<PlanPerformerCubit>().linkInteraction(
        plan,
        interaction.id,
      );
    }
    _closeWith(InteractionSaved(interaction));
  }

  @override
  Widget build(BuildContext context) {
    final form = context.watch<InteractionFormHolderCubit>().state;
    final performer = context.watch<InteractionPerformerCubit>().state;
    final plan =
        widget.plan ?? context.watch<InteractionPlanWatcherCubit>().state;
    final isBusy = performer.maybeWhen(
      inProgress: () => true,
      orElse: () => false,
    );
    final error = performer.whenOrNull(failure: (message) => message);
    final onSave = form.canSave && !isBusy ? _save : null;
    final labelStyle = context.text.labelLarge?.copyWith(
      color: context.colors.textSecondary,
    );

    return BlocListener<InteractionPerformerCubit, InteractionPerformerState>(
      listener: (context, state) => state.whenOrNull<void>(
        saved: _saved,
        deleted: () => _closeWith(const InteractionDeleted()),
      ),
      child: PopScope(
        // Leaving with edits asks first; see _leave.
        canPop: _mayLeave || !_form.hasChanges,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _leave();
        },
        child: PageShortcuts(
          // Ctrl+S saves, like the Save button (D039).
          shortcuts: {
            const SingleActivator(LogicalKeyboardKey.keyS, control: true): () =>
                onSave?.call(),
          },
          child: Scaffold(
            appBar: AppBar(
              leading: IconButton(
                tooltip: 'Close',
                icon: const Icon(Icons.close),
                onPressed: _leave,
              ),
              title: Text(
                form.isEditing ? 'Edit interaction' : 'Log interaction',
              ),
            ),
            body: Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(
                      OrbitSpacing.screen,
                      OrbitSpacing.sm,
                      OrbitSpacing.screen,
                      OrbitSpacing.xxxl,
                    ).readable(context),
                    children: [
                      if (plan != null) ...[
                        PlanOrigin(title: plan.title),
                        const SizedBox(height: OrbitSpacing.md),
                      ],
                      Text('Who', style: labelStyle),
                      const SizedBox(height: OrbitSpacing.sm),
                      const ParticipantPicker(),
                      const SizedBox(height: OrbitSpacing.lg),
                      MomentChips(
                        moment: form.moment,
                        onChanged: _form.setWallTime,
                        subject: 'interaction',
                      ),
                      const SizedBox(height: OrbitSpacing.lg),
                      InteractionTypePicker(
                        selected: form.type,
                        onChanged: _form.setType,
                      ),
                      const SizedBox(height: OrbitSpacing.xl),
                      Text('How did it go?', style: labelStyle),
                      const SizedBox(height: OrbitSpacing.xs),
                      ScorePicker(
                        selected: form.rating,
                        name: 'How it went',
                        lowLabel: 'Badly',
                        onPicked: _form.setRating,
                      ),
                      const SizedBox(height: OrbitSpacing.xl),
                      const MoodAfterField(),
                      const SizedBox(height: OrbitSpacing.xl),
                      TextField(
                        controller: _differently,
                        minLines: 3,
                        maxLines: 8,
                        maxLength: InteractionFormHolderCubit.textMaxLength,
                        buildCounter: softCounter,
                        textCapitalization: TextCapitalization.sentences,
                        onChanged: _form.setDoDifferently,
                        // The field that matters most in the app: a little more
                        // room and a word on why.
                        decoration: const InputDecoration(
                          labelText: 'What would you do differently next time?',
                          helperText: 'The note that helps most, later on',
                          alignLabelWithHint: true,
                        ),
                      ),
                      const SizedBox(height: OrbitSpacing.md),
                      MoreSection(
                        contents: 'What went well, mistakes, tags',
                        startsOpen: _opensMore,
                        children: [
                          TextField(
                            controller: _wentWell,
                            minLines: 2,
                            maxLines: 5,
                            maxLength: InteractionFormHolderCubit.textMaxLength,
                            buildCounter: softCounter,
                            textCapitalization: TextCapitalization.sentences,
                            onChanged: _form.setWentWell,
                            decoration: const InputDecoration(
                              labelText: 'What went well?',
                              alignLabelWithHint: true,
                            ),
                          ),
                          const SizedBox(height: OrbitSpacing.md),
                          const InteractionTagField(
                            kind: TagKind.mistake,
                            title: 'Mistakes',
                            addLabel: 'Add mistake',
                            hint:
                                'Got defensive, interrupted… Naming them helps you '
                                'notice.',
                          ),
                          const SizedBox(height: OrbitSpacing.lg),
                          const InteractionTagField(
                            kind: TagKind.interaction,
                            title: 'Tags',
                            addLabel: 'Add tag',
                            hint: 'Deep talk, argument, work…',
                          ),
                        ],
                      ),
                      if (form.isEditing) ...[
                        const SizedBox(height: OrbitSpacing.xxl),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                            onPressed: isBusy ? null : _delete,
                            style: TextButton.styleFrom(
                              foregroundColor: Theme.of(context)
                                  .colorScheme
                                  .error,
                            ),
                            icon: const Icon(Icons.delete_outline),
                            label: const Text('Delete interaction'),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                FormSaveBar(onSave: onSave, error: error),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
