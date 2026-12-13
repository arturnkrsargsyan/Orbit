import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/core/ui/widgets/sliding_segments.dart';
import 'package:orbit/presentation/core/utils/date_labels.dart';
import 'package:orbit/presentation/plans/utils/plan_labels.dart';
import 'package:orbit/presentation/plans/widgets/when_stepper.dart';
import 'package:orbit_core/orbit_core.dart';

/// When a plan should happen: a year, a month or a day, as precise as you
/// know (vault: Plans). With "On their birthday" for each picked person
/// whose birthday is known.
///
/// Someday isn't a tab: it's no date at all, so it needs nothing more,
/// unlike the others. Nothing picked means someday; the ✕ next to a date
/// goes back to it.
class PlanWhenPicker extends StatelessWidget {
  const PlanWhenPicker({
    required this.when,
    required this.today,
    required this.onKind,
    required this.onChanged,
    this.birthdays = const [],
    super.key,
  });

  final PlanWhen when;
  final LocalDate today;
  final ValueChanged<PlanWhenKind> onKind;
  final ValueChanged<PlanWhen> onChanged;

  /// Picked people with a known birthday day and month.
  final List<Person> birthdays;

  /// Plans are for the years ahead; further than this is "someday".
  static const int yearsAhead = 10;

  /// The row under the tabs is at least this tall: a tap target's height.
  static const double _detailHeight = 48;

  static const double _iconSize = 18;

  static const _segments = [
    SlidingSegment(
      value: PlanWhenKind.year,
      label: 'Year',
      icon: Icons.event_note_outlined,
    ),
    SlidingSegment(
      value: PlanWhenKind.month,
      label: 'Month',
      icon: Icons.calendar_month_outlined,
    ),
    SlidingSegment(
      value: PlanWhenKind.day,
      label: 'Day',
      icon: Icons.today_outlined,
    ),
  ];

  Future<void> _pickDay(BuildContext context) async {
    final current = when.date ?? today;
    final first = current.isBefore(today) ? current : today;
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(current.year, current.month, current.day),
      firstDate: DateTime(first.year, first.month, first.day),
      lastDate: DateTime(today.year + yearsAhead, 12, 31),
    );
    if (picked != null) {
      onChanged(
        PlanWhen.onDay(LocalDate(picked.year, picked.month, picked.day)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final year = when.year;
    final month = when.month;
    final date = when.date;
    final lastYear = today.year + yearsAhead;
    final thisMonth = LocalDate(today.year, today.month, 1);

    final Widget? detail = switch (when.kind) {
      PlanWhenKind.someday => null,
      PlanWhenKind.year => WhenStepper(
        label: '$year',
        onPrevious: year! > today.year
            ? () => onChanged(PlanWhen.inYear(year - 1))
            : null,
        onNext: () =>
            onChanged(PlanWhen.inYear(year < lastYear ? year + 1 : year)),
      ),
      PlanWhenKind.month => WhenStepper(
        label: DateLabels.monthYear(year!, month!),
        onPrevious: LocalDate(year, month, 1).isAfter(thisMonth)
            ? () => onChanged(
                month == 1
                    ? PlanWhen.inMonth(year - 1, 12)
                    : PlanWhen.inMonth(year, month - 1),
              )
            : null,
        onNext: () => onChanged(
          month == 12
              ? PlanWhen.inMonth(year + 1, 1)
              : PlanWhen.inMonth(year, month + 1),
        ),
      ),
      PlanWhenKind.day => OutlinedButton.icon(
        onPressed: () => _pickDay(context),
        icon: const Icon(Icons.event_outlined),
        label: Text(DateLabels.fullDate(date!, today)),
      ),
    };

    final colors = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SlidingSegments<PlanWhenKind>(
          segments: _segments,
          selected: detail == null ? null : when.kind,
          onChanged: onKind,
        ),
        const SizedBox(height: OrbitSpacing.sm),
        if (detail == null)
          // About a date row's height, so picking one barely moves anything.
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: _detailHeight),
            child: Row(
              children: [
                Icon(
                  Icons.cloud_outlined,
                  size: _iconSize,
                  color: colors.textSecondary,
                ),
                const SizedBox(width: OrbitSpacing.sm),
                Expanded(
                  child: Text(
                    'Someday · no date yet',
                    style: context.text.bodyMedium?.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          )
        else
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: _detailHeight),
            child: Row(
              children: [
                Expanded(child: detail),
                IconButton(
                  tooltip: 'No date',
                  icon: const Icon(Icons.close),
                  onPressed: () => onChanged(PlanWhen.someday),
                ),
              ],
            ),
          ),
        if (birthdays.isNotEmpty) ...[
          const SizedBox(height: OrbitSpacing.sm),
          Wrap(
            spacing: OrbitSpacing.sm,
            runSpacing: OrbitSpacing.sm,
            children: [
              for (final person in birthdays)
                Builder(
                  builder: (context) {
                    final next = person.birthday.nextAnniversary(today)!;
                    return ChoiceChip(
                      showCheckmark: false,
                      avatar: const Icon(Icons.cake_outlined, size: 18),
                      label: Text('On ${PlanLabels.birthday(person.name)}'),
                      selected: date == next,
                      onSelected: (_) => onChanged(PlanWhen.onDay(next)),
                    );
                  },
                ),
            ],
          ),
        ],
      ],
    );
  }
}
