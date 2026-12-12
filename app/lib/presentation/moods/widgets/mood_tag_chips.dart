import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/moods/mood_form_holder/mood_form_holder_cubit.dart';
import 'package:orbit/application/moods/mood_tags_watcher/mood_tags_watcher_cubit.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit_core/orbit_core.dart';

/// Mood tags as chips, most used first, plus an inline "Add tag" field.
class MoodTagChips extends StatefulWidget {
  const MoodTagChips({super.key});

  /// Shown before "Show all", so the sheet stays short.
  static const int collapsedCount = 12;

  @override
  State<MoodTagChips> createState() => _MoodTagChipsState();
}

class _MoodTagChipsState extends State<MoodTagChips> {
  final _label = TextEditingController();
  final _focus = FocusNode();
  bool _adding = false;
  bool _expanded = false;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _label.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _startAdding() {
    setState(() {
      _adding = true;
      _error = null;
    });
    _focus.requestFocus();
  }

  void _stopAdding() => setState(() {
    _adding = false;
    _error = null;
    _label.clear();
  });

  Future<void> _submit() async {
    final label = _label.text;
    if (TagLabel.normalise(label).isEmpty) return _stopAdding();
    setState(() => _saving = true);
    final ok = await context.read<MoodFormHolderCubit>().addTag(label);
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) {
      _stopAdding();
    } else {
      setState(() => _error = 'Couldn’t add this tag. Please try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final tags = context.select<MoodTagsWatcherCubit, List<Tag>>(
      (cubit) => cubit.state.maybeWhen(
        success: (tags) => tags,
        orElse: () => const [],
      ),
    );
    final selected = context.select<MoodFormHolderCubit, Set<String>>(
      (cubit) => cubit.state.tagIds,
    );

    // Selected tags always show, even when they fall past the cut.
    final visible = _expanded || tags.length <= MoodTagChips.collapsedCount
        ? tags
        : [
            for (var i = 0; i < tags.length; i++)
              if (i < MoodTagChips.collapsedCount ||
                  selected.contains(tags[i].id))
                tags[i],
          ];
    final hidden = tags.length - visible.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Tags',
          style: context.text.labelLarge?.copyWith(color: colors.textSecondary),
        ),
        const SizedBox(height: OrbitSpacing.sm),
        AnimatedSize(
          duration: const Duration(milliseconds: 200),
          alignment: Alignment.topLeft,
          child: Wrap(
            spacing: OrbitSpacing.sm,
            runSpacing: OrbitSpacing.sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final tag in visible)
                FilterChip(
                  label: Text(tag.label),
                  selected: selected.contains(tag.id),
                  onSelected: (_) =>
                      context.read<MoodFormHolderCubit>().toggleTag(tag.id),
                ),
              if (hidden > 0)
                ActionChip(
                  label: Text('Show all ($hidden more)'),
                  onPressed: () => setState(() => _expanded = true),
                ),
              if (_adding)
                // About two chips wide: room for a longer tag while the field
                // still sits inline with the chips.
                SizedBox(
                  width: 200,
                  child: TextField(
                    controller: _label,
                    focusNode: _focus,
                    enabled: !_saving,
                    textInputAction: TextInputAction.done,
                    textCapitalization: TextCapitalization.none,
                    onSubmitted: (_) => _submit(),
                    onTapOutside: (_) {
                      if (_label.text.trim().isEmpty) _stopAdding();
                    },
                    decoration: InputDecoration(
                      isDense: true,
                      hintText: 'New tag',
                      suffixIcon: IconButton(
                        tooltip: 'Add',
                        icon: const Icon(Icons.check, size: 20),
                        onPressed: _saving ? null : _submit,
                      ),
                    ),
                  ),
                )
              else
                ActionChip(
                  avatar: const Icon(Icons.add, size: 18),
                  label: const Text('Add tag'),
                  onPressed: _startAdding,
                ),
            ],
          ),
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: OrbitSpacing.sm),
            child: Text(
              _error!,
              style: context.text.labelMedium?.copyWith(
                color: Theme.of(context).colorScheme.error,
              ),
            ),
          ),
        if (tags.isEmpty && !_adding)
          Padding(
            padding: const EdgeInsets.only(top: OrbitSpacing.sm),
            child: Text(
              'Words like tired or calm. They help Insights later.',
              style: context.text.labelMedium?.copyWith(
                color: colors.textSecondary,
              ),
            ),
          ),
      ],
    );
  }
}
