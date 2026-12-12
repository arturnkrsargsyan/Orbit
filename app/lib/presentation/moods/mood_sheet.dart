import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/moods/mood_form_holder/mood_form_holder_cubit.dart';
import 'package:orbit/application/moods/mood_performer/mood_performer_cubit.dart';
import 'package:orbit/di/locator.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/core/ui/widgets/mood_scale_picker.dart';
import 'package:orbit/presentation/moods/widgets/delete_mood_dialog.dart';
import 'package:orbit/presentation/moods/widgets/mood_tag_chips.dart';
import 'package:orbit/presentation/moods/widgets/mood_time_row.dart';
import 'package:orbit_core/orbit_core.dart';

/// What happened in the mood sheet.
sealed class MoodSheetResult {
  const MoodSheetResult();
}

final class MoodSaved extends MoodSheetResult {
  const MoodSaved(this.entry);
  final MoodEntry entry;
}

final class MoodDeleted extends MoodSheetResult {
  const MoodDeleted();
}

/// Opens the sheet for a new mood ([score] already picked, on [day]) or for
/// editing [entry]. Completes with what happened, or null if dismissed.
Future<MoodSheetResult?> showMoodSheet(
  BuildContext context, {
  Score? score,
  LocalDate? day,
  MoodEntry? entry,
}) => showModalBottomSheet<MoodSheetResult>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (_) => MultiBlocProvider(
    providers: [
      BlocProvider(
        create: (_) {
          final form = Locator.moodFormHolderCubit;
          if (entry != null) {
            form.startEdit(entry);
          } else {
            form.startNew(score: score, day: day);
          }
          return form;
        },
      ),
      BlocProvider(create: (_) => Locator.moodPerformerCubit),
      BlocProvider(create: (_) => Locator.moodTagsWatcherCubit..start()),
    ],
    child: const _MoodSheet(),
  ),
);

class _MoodSheet extends StatefulWidget {
  const _MoodSheet();

  @override
  State<_MoodSheet> createState() => _MoodSheetState();
}

class _MoodSheetState extends State<_MoodSheet> {
  late final TextEditingController _note = TextEditingController(
    text: context.read<MoodFormHolderCubit>().state.note,
  );

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _confirmDelete(String id) async {
    final confirmed = await showDeleteMoodDialog(context);
    if (!confirmed || !mounted) return;
    await context.read<MoodPerformerCubit>().delete(id);
  }

  @override
  Widget build(BuildContext context) {
    final form = context.watch<MoodFormHolderCubit>().state;
    final performer = context.watch<MoodPerformerCubit>().state;
    final isBusy = performer.maybeWhen(
      inProgress: () => true,
      orElse: () => false,
    );
    final error = performer.maybeWhen(
      failure: (message) => message,
      orElse: () => null,
    );
    final editingId = form.editingId;

    return BlocListener<MoodPerformerCubit, MoodPerformerState>(
      listener: (context, state) => state.whenOrNull<void>(
        saved: (entry) {
          unawaited(HapticFeedback.lightImpact());
          Navigator.of(context).pop(MoodSaved(entry));
        },
        deleted: () => Navigator.of(context).pop(const MoodDeleted()),
      ),
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            OrbitSpacing.screen,
            0,
            OrbitSpacing.screen,
            OrbitSpacing.xl,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      form.isEditing ? 'Edit mood' : 'New mood',
                      style: context.text.titleLarge,
                    ),
                  ),
                  if (editingId != null)
                    IconButton(
                      tooltip: 'Delete mood',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: isBusy
                          ? null
                          : () => _confirmDelete(editingId),
                    ),
                ],
              ),
              const SizedBox(height: OrbitSpacing.sm),
              MoodScalePicker(
                selected: form.score,
                onPicked: context.read<MoodFormHolderCubit>().setScore,
              ),
              const SizedBox(height: OrbitSpacing.lg),
              const MoodTimeRow(),
              const SizedBox(height: OrbitSpacing.xl),
              const MoodTagChips(),
              const SizedBox(height: OrbitSpacing.xl),
              TextField(
                controller: _note,
                onChanged: context.read<MoodFormHolderCubit>().setNote,
                minLines: 2,
                maxLines: 5,
                maxLength: MoodFormHolderCubit.noteMaxLength,
                maxLengthEnforcement: MaxLengthEnforcement.enforced,
                textCapitalization: TextCapitalization.sentences,
                keyboardType: TextInputType.multiline,
                decoration: const InputDecoration(
                  hintText: 'Add a note (optional)',
                ),
                // The counter appears only in the last 100 characters before
                // the limit: until then it is just noise under the note.
                buildCounter:
                    (
                      context, {
                      required currentLength,
                      required isFocused,
                      required maxLength,
                    }) => currentLength < (maxLength ?? 0) - 100
                    ? null
                    : Text('$currentLength / $maxLength'),
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 200),
                child: error == null
                    ? const SizedBox(width: double.infinity)
                    : Padding(
                        padding: const EdgeInsets.only(top: OrbitSpacing.md),
                        child: Text(
                          error,
                          style: context.text.bodyMedium?.copyWith(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ),
              ),
              const SizedBox(height: OrbitSpacing.lg),
              FilledButton(
                onPressed: form.canSave && !isBusy
                    ? () => context.read<MoodPerformerCubit>().save(
                        context.read<MoodFormHolderCubit>().state,
                      )
                    : null,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 150),
                  child: isBusy
                      ? const SizedBox.square(
                          key: ValueKey('busy'),
                          dimension: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(
                          form.isEditing ? 'Save changes' : 'Save mood',
                          key: const ValueKey('label'),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
