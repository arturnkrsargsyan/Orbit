import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/people/person_form_holder/person_form_holder_cubit.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/core/utils/date_labels.dart';

/// A date where every part is optional: Day ▾, Month ▾ and a typed Year in
/// one row. You often know only the month of a birthday, or only the year
/// you met (D030, D061).
///
/// Stateful for the year's text field and focus: a problem is shown once
/// the user leaves the year, not while "19…" is still being typed.
class DateDraftField extends StatefulWidget {
  const DateDraftField({
    required this.label,
    required this.draft,
    required this.onChanged,
    this.error,
    this.preview,
    super.key,
  });

  final String label;
  final DateDraft draft;
  final ValueChanged<DateDraft> onChanged;

  /// What's wrong with the date, if anything.
  final String? error;

  /// A friendly reading of a valid date, e.g. "Known for 6 years".
  final String? preview;

  static const int _yearDigits = 4;

  @override
  State<DateDraftField> createState() => _DateDraftFieldState();
}

class _DateDraftFieldState extends State<DateDraftField> {
  late final _year = TextEditingController(text: widget.draft.yearText);
  final _yearFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    _yearFocus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _year.dispose();
    _yearFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final draft = widget.draft;
    final error = _yearFocus.hasFocus ? null : widget.error;
    final preview = widget.preview;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.label,
          style: context.text.labelLarge?.copyWith(color: colors.textSecondary),
        ),
        const SizedBox(height: OrbitSpacing.sm),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 2,
              child: DropdownButtonFormField<int?>(
                initialValue: draft.day,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Day'),
                items: [
                  const DropdownMenuItem(child: Text('—')),
                  for (var day = 1; day <= 31; day++)
                    DropdownMenuItem(value: day, child: Text('$day')),
                ],
                onChanged: (day) => widget.onChanged(draft.copyWith(day: day)),
              ),
            ),
            const SizedBox(width: OrbitSpacing.sm),
            Expanded(
              flex: 3,
              child: DropdownButtonFormField<int?>(
                initialValue: draft.month,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Month'),
                items: [
                  const DropdownMenuItem(child: Text('—')),
                  for (var month = 1; month <= 12; month++)
                    DropdownMenuItem(
                      value: month,
                      // Three letters keep the row on narrow phones.
                      child: Text(DateLabels.months[month - 1].substring(0, 3)),
                    ),
                ],
                onChanged: (month) =>
                    widget.onChanged(draft.copyWith(month: month)),
              ),
            ),
            const SizedBox(width: OrbitSpacing.sm),
            Expanded(
              flex: 3,
              child: TextField(
                controller: _year,
                focusNode: _yearFocus,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(DateDraftField._yearDigits),
                ],
                decoration: const InputDecoration(labelText: 'Year'),
                onChanged: (text) =>
                    widget.onChanged(draft.copyWith(yearText: text)),
              ),
            ),
          ],
        ),
        if (error != null || preview != null)
          Padding(
            padding: const EdgeInsets.only(
              top: OrbitSpacing.xs,
              left: OrbitSpacing.xs,
            ),
            child: Text(
              error ?? preview!,
              style: context.text.labelMedium?.copyWith(
                color: error != null
                    ? Theme.of(context).colorScheme.error
                    : colors.textSecondary,
              ),
            ),
          ),
      ],
    );
  }
}
