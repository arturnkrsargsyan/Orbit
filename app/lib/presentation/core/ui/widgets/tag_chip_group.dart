import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit_core/orbit_core.dart';

/// Tags of one kind as chips, plus an inline field to add a new one. Used
/// for mood tags and for a person's roles, traits, interests, feelings
/// and appearance.
///
/// Only draws: the caller says which tags exist and are picked, and what
/// toggling and adding do.
class TagChipGroup extends StatefulWidget {
  const TagChipGroup({
    required this.title,
    required this.tags,
    required this.selectedIds,
    required this.onToggle,
    required this.onAdd,
    this.addLabel = 'Add tag',
    this.emptyHint,
    super.key,
  });

  final String title;

  /// Most used first.
  final List<Tag> tags;
  final Set<String> selectedIds;
  final ValueChanged<String> onToggle;

  /// Finds or creates a tag with the label and selects it; false if that
  /// failed.
  final Future<bool> Function(String label) onAdd;
  final String addLabel;

  /// Shown while there are no tags yet, e.g. "Words like tired or calm".
  final String? emptyHint;

  /// Shown before "Show all", so a long list doesn't push the rest of the
  /// form away.
  static const int collapsedCount = 12;

  /// About two chips wide: room for a longer tag while the field still sits
  /// inline with the chips.
  static const double _fieldWidth = 200;

  @override
  State<TagChipGroup> createState() => _TagChipGroupState();
}

class _TagChipGroupState extends State<TagChipGroup> {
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
    final ok = await widget.onAdd(label);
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
    final tags = widget.tags;
    final selected = widget.selectedIds;
    const cut = TagChipGroup.collapsedCount;

    // Selected tags always show, even when they fall past the cut.
    final visible = _expanded || tags.length <= cut
        ? tags
        : [
            for (var i = 0; i < tags.length; i++)
              if (i < cut || selected.contains(tags[i].id)) tags[i],
          ];
    final hidden = tags.length - visible.length;
    final hint = widget.emptyHint;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.title,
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
                  onSelected: (_) => widget.onToggle(tag.id),
                ),
              if (hidden > 0)
                ActionChip(
                  label: Text('Show all ($hidden more)'),
                  onPressed: () => setState(() => _expanded = true),
                ),
              if (_adding)
                SizedBox(
                  width: TagChipGroup._fieldWidth,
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
                  label: Text(widget.addLabel),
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
        if (hint != null && tags.isEmpty && !_adding)
          Padding(
            padding: const EdgeInsets.only(top: OrbitSpacing.sm),
            child: Text(
              hint,
              style: context.text.labelMedium?.copyWith(
                color: colors.textSecondary,
              ),
            ),
          ),
      ],
    );
  }
}
