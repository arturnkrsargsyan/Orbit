import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/people/utils/person_labels.dart';

/// How often you'd like to be in touch: a few common choices, a custom
/// number of days, or no goal. Reconnect (Stage 07) uses it.
class ContactGoalPicker extends StatelessWidget {
  const ContactGoalPicker({
    required this.days,
    required this.onChanged,
    super.key,
  });

  /// Null for no goal.
  final int? days;
  final ValueChanged<int?> onChanged;

  /// Days for each preset, labelled through [PersonLabels.contactGoal].
  static const List<int> _presets = [7, 14, 30, 90];

  /// A year is the longest goal that still means "keep in touch".
  static const int _maxDays = 365;

  Future<void> _pickCustom(BuildContext context) async {
    final picked = await showDialog<int>(
      context: context,
      builder: (_) => _CustomGoalDialog(initial: days),
    );
    if (picked != null) onChanged(picked);
  }

  @override
  Widget build(BuildContext context) {
    final current = days;
    final isCustom = current != null && !_presets.contains(current);
    return Wrap(
      spacing: OrbitSpacing.sm,
      runSpacing: OrbitSpacing.sm,
      children: [
        ChoiceChip(
          label: const Text('No goal'),
          selected: current == null,
          onSelected: (_) => onChanged(null),
        ),
        for (final preset in _presets)
          ChoiceChip(
            label: Text(PersonLabels.contactGoal(preset)),
            selected: current == preset,
            onSelected: (_) => onChanged(preset),
          ),
        ChoiceChip(
          label: Text(isCustom ? PersonLabels.contactGoal(current) : 'Custom…'),
          selected: isCustom,
          onSelected: (_) => _pickCustom(context),
        ),
      ],
    );
  }
}

class _CustomGoalDialog extends StatefulWidget {
  const _CustomGoalDialog({required this.initial});

  final int? initial;

  @override
  State<_CustomGoalDialog> createState() => _CustomGoalDialogState();
}

class _CustomGoalDialogState extends State<_CustomGoalDialog> {
  late final _controller = TextEditingController(
    text: widget.initial?.toString() ?? '',
  );

  int? get _days {
    final days = int.tryParse(_controller.text);
    return days != null && days >= 1 && days <= ContactGoalPicker._maxDays
        ? days
        : null;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final days = _days;
    return AlertDialog(
      title: const Text('Every how many days?'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        onChanged: (_) => setState(() {}),
        decoration: const InputDecoration(
          suffixText: 'days',
          helperText: 'From 1 to ${ContactGoalPicker._maxDays}',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: days == null
              ? null
              : () => Navigator.of(context).pop(days),
          child: const Text('Set'),
        ),
      ],
    );
  }
}
