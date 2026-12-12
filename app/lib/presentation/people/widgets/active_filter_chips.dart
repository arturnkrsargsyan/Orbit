import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/people/people_watcher/people_watcher_cubit.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/people/widgets/people_filter_labels.dart';
import 'package:orbit_core/orbit_core.dart';

/// The filters that are on, as chips under the search field. The ✕ on a
/// chip turns that filter off, so nobody wonders why someone is missing.
class ActiveFilterChips extends StatelessWidget {
  const ActiveFilterChips({
    required this.filter,
    required this.onChanged,
    super.key,
  });

  final PeopleFilter filter;
  final ValueChanged<PeopleFilter> onChanged;

  @override
  Widget build(BuildContext context) {
    final gap = filter.desiredGap;
    final contact = filter.lastContact;
    return Wrap(
      spacing: OrbitSpacing.sm,
      runSpacing: OrbitSpacing.sm,
      children: [
        for (final tag in filter.tags)
          _chip(
            tag.label,
            () =>
                onChanged(filter.copyWith(tags: {...filter.tags}..remove(tag))),
          ),
        if (filter.hasClosenessRange)
          _chip(
            'Closeness ${filter.minCloseness}–${filter.maxCloseness}',
            () => onChanged(
              filter.copyWith(minCloseness: Score.min, maxCloseness: Score.max),
            ),
          ),
        if (gap != null)
          _chip(
            PeopleFilterLabels.desiredGap[gap]!,
            () => onChanged(filter.copyWith(desiredGap: null)),
          ),
        if (contact != null)
          _chip(
            PeopleFilterLabels.lastContact[contact]!,
            () => onChanged(filter.copyWith(lastContact: null)),
          ),
        if (filter.showArchived)
          _chip(
            'Archived',
            () => onChanged(filter.copyWith(showArchived: false)),
          ),
      ],
    );
  }

  Widget _chip(String label, VoidCallback onRemove) => InputChip(
    label: Text(label),
    onDeleted: onRemove,
    deleteButtonTooltipMessage: 'Remove filter',
  );
}
