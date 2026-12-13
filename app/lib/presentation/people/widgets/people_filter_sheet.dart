import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/people/people_watcher/people_watcher_cubit.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/people/widgets/people_filter_labels.dart';
import 'package:orbit_core/orbit_core.dart';

/// Opens the People filters. Changes are a draft until "Show N people", so
/// the count says what you'll get before you leave the sheet. Returns the
/// new filter, or null when dismissed.
Future<PeopleFilter?> showPeopleFilterSheet(
  BuildContext context, {
  required PeopleFilter filter,
  required Map<TagKind, List<Tag>> tags,
  required int Function(PeopleFilter) countFor,
}) => showModalBottomSheet<PeopleFilter>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  // The list drives the sheet: pulling down from its top slides the whole
  // sheet down and, past the smallest size, closes it. A plain list inside
  // the sheet would just scroll, leaving almost nothing to drag.
  builder: (_) => DraggableScrollableSheet(
    expand: false,
    initialChildSize: _PeopleFilterSheet.maxSize,
    maxChildSize: _PeopleFilterSheet.maxSize,
    minChildSize: _PeopleFilterSheet.closeBelow,
    builder: (_, scrollController) => _PeopleFilterSheet(
      initial: filter,
      tags: tags,
      countFor: countFor,
      scrollController: scrollController,
    ),
  ),
);

class _PeopleFilterSheet extends StatefulWidget {
  const _PeopleFilterSheet({
    required this.initial,
    required this.tags,
    required this.countFor,
    required this.scrollController,
  });

  /// Share of the screen the sheet opens at: the filters need the room, and
  /// a strip of the list stays visible to tap away to.
  static const double maxSize = 0.9;

  /// Dragged down to this share of the screen, the sheet closes: a clear,
  /// deliberate pull, not a nudge.
  static const double closeBelow = 0.6;

  final PeopleFilter initial;
  final Map<TagKind, List<Tag>> tags;
  final int Function(PeopleFilter) countFor;
  final ScrollController scrollController;

  static const _kindTitles = {
    TagKind.role: 'Roles',
    TagKind.feeling: 'How you feel',
    TagKind.trait: 'Traits',
    TagKind.habit: 'Habits',
  };

  @override
  State<_PeopleFilterSheet> createState() => _PeopleFilterSheetState();
}

class _PeopleFilterSheetState extends State<_PeopleFilterSheet> {
  late PeopleFilter _draft = widget.initial;

  void _update(PeopleFilter draft) => setState(() => _draft = draft);

  void _toggleTag(Tag tag) {
    final tags = {..._draft.tags};
    if (!tags.remove(tag)) tags.add(tag);
    _update(_draft.copyWith(tags: tags));
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.countFor(_draft);
    return Column(
      children: [
        Expanded(
          child: ListView(
            controller: widget.scrollController,
            padding: const EdgeInsets.fromLTRB(
              OrbitSpacing.screen,
              0,
              OrbitSpacing.screen,
              OrbitSpacing.lg,
            ),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Filter people',
                      style: context.text.titleLarge,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              for (final MapEntry(key: kind, value: title)
                  in _PeopleFilterSheet._kindTitles.entries)
                if (widget.tags[kind] case final tags? when tags.isNotEmpty)
                  _Section(
                    title: title,
                    child: Wrap(
                      spacing: OrbitSpacing.sm,
                      runSpacing: OrbitSpacing.sm,
                      children: [
                        for (final tag in tags)
                          FilterChip(
                            label: Text(tag.label),
                            selected: _draft.tags.contains(tag),
                            onSelected: (_) => _toggleTag(tag),
                          ),
                      ],
                    ),
                  ),
              _Section(
                title:
                    'Closeness ${_draft.minCloseness}–${_draft.maxCloseness}',
                child: RangeSlider(
                  min: Score.min.toDouble(),
                  max: Score.max.toDouble(),
                  divisions: Score.max - Score.min,
                  values: RangeValues(
                    _draft.minCloseness.toDouble(),
                    _draft.maxCloseness.toDouble(),
                  ),
                  labels: RangeLabels(
                    '${_draft.minCloseness}',
                    '${_draft.maxCloseness}',
                  ),
                  onChanged: (values) => _update(
                    _draft.copyWith(
                      minCloseness: values.start.round(),
                      maxCloseness: values.end.round(),
                    ),
                  ),
                ),
              ),
              _Section(
                title: 'Desired closeness',
                child: _Choices<DesiredGapFilter>(
                  labels: PeopleFilterLabels.desiredGap,
                  selected: _draft.desiredGap,
                  onSelected: (gap) =>
                      _update(_draft.copyWith(desiredGap: gap)),
                ),
              ),
              _Section(
                title: 'Last contact',
                child: _Choices<LastContactFilter>(
                  labels: PeopleFilterLabels.lastContact,
                  selected: _draft.lastContact,
                  onSelected: (contact) =>
                      _update(_draft.copyWith(lastContact: contact)),
                ),
              ),
              const SizedBox(height: OrbitSpacing.md),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Show archived people'),
                subtitle: const Text('Only them, instead of everyone else'),
                value: _draft.showArchived,
                onChanged: (show) =>
                    _update(_draft.copyWith(showArchived: show)),
              ),
            ],
          ),
        ),
        const Divider(),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            OrbitSpacing.screen,
            OrbitSpacing.sm,
            OrbitSpacing.screen,
            OrbitSpacing.lg,
          ),
          child: Row(
            children: [
              TextButton(
                onPressed: _draft.isEmpty
                    ? null
                    : () => _update(const PeopleFilter()),
                child: const Text('Clear all'),
              ),
              const SizedBox(width: OrbitSpacing.md),
              Expanded(
                child: FilledButton(
                  onPressed: () => Navigator.of(context).pop(_draft),
                  child: Text(
                    count == 1 ? 'Show 1 person' : 'Show $count people',
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: OrbitSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: context.text.labelLarge?.copyWith(
              color: context.colors.textSecondary,
            ),
          ),
          const SizedBox(height: OrbitSpacing.sm),
          child,
        ],
      ),
    );
  }
}

/// "Any" plus one chip per option; picking the picked one again goes back
/// to "Any".
class _Choices<T> extends StatelessWidget {
  const _Choices({
    required this.labels,
    required this.selected,
    required this.onSelected,
  });

  final Map<T, String> labels;
  final T? selected;
  final ValueChanged<T?> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: OrbitSpacing.sm,
      runSpacing: OrbitSpacing.sm,
      children: [
        ChoiceChip(
          label: const Text('Any'),
          selected: selected == null,
          onSelected: (_) => onSelected(null),
        ),
        for (final MapEntry(key: value, value: label) in labels.entries)
          ChoiceChip(
            label: Text(label),
            selected: selected == value,
            onSelected: (_) => onSelected(selected == value ? null : value),
          ),
      ],
    );
  }
}
