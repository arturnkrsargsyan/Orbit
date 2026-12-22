import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/core/ui/widgets/filter_choices.dart';
import 'package:orbit/presentation/core/ui/widgets/filter_section.dart';
import 'package:orbit/presentation/core/ui/widgets/orbit_sheet.dart';
import 'package:orbit/presentation/people/widgets/people_filter_labels.dart';
import 'package:orbit_core/orbit_core.dart';

/// Opens the People filters, the same for the list and the map. Changes are
/// a draft until "Show N people", so the count says what you'll get before
/// you leave the sheet. Returns the new filter, or null when dismissed.
///
/// [onMap] leaves out what the map can't show: archived people.
Future<PeopleFilter?> showPeopleFilterSheet(
  BuildContext context, {
  required PeopleFilter filter,
  required Map<TagKind, List<Tag>> tags,
  required int Function(PeopleFilter) countFor,
  bool onMap = false,
}) => OrbitSheet.showDraggable<PeopleFilter>(
  context: context,
  // The list drives the sheet: pulling down from its top slides the whole
  // sheet down and, past the smallest size, closes it. A plain list inside
  // the sheet would just scroll, leaving almost nothing to drag.
  maxSize: _PeopleFilterSheet.maxSize,
  closeBelow: _PeopleFilterSheet.closeBelow,
  builder: (_, scrollController) => _PeopleFilterSheet(
    initial: filter,
    tags: tags,
    countFor: countFor,
    onMap: onMap,
    scrollController: scrollController,
  ),
);

class _PeopleFilterSheet extends StatefulWidget {
  const _PeopleFilterSheet({
    required this.initial,
    required this.tags,
    required this.countFor,
    required this.onMap,
    this.scrollController,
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
  final bool onMap;

  /// Drags the sheet on phones; null in a dialog.
  final ScrollController? scrollController;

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
              if (widget.onMap)
                Text(
                  'Everyone else fades, so the map stays where it is.',
                  style: context.text.bodySmall?.copyWith(
                    color: context.colors.textSecondary,
                  ),
                ),
              for (final MapEntry(key: kind, value: title)
                  in FilterSection.tagKindTitles.entries)
                if (widget.tags[kind] case final tags? when tags.isNotEmpty)
                  FilterSection(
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
              FilterSection(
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
              FilterSection(
                title: 'Desired closeness',
                child: FilterChoices<DesiredGapFilter>(
                  labels: PeopleFilterLabels.desiredGap,
                  selected: _draft.desiredGap,
                  onSelected: (gap) =>
                      _update(_draft.copyWith(desiredGap: gap)),
                ),
              ),
              FilterSection(
                title: 'Last seen',
                child: FilterChoices<LastSeenFilter>(
                  labels: PeopleFilterLabels.lastSeen,
                  selected: _draft.lastSeen,
                  onSelected: (seen) =>
                      _update(_draft.copyWith(lastSeen: seen)),
                ),
              ),
              if (!widget.onMap) ...[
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
