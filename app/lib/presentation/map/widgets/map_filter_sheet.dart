import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/core/ui/widgets/filter_choices.dart';
import 'package:orbit/presentation/core/ui/widgets/filter_section.dart';
import 'package:orbit/presentation/map/widgets/map_labels.dart';
import 'package:orbit_core/orbit_core.dart';

/// Opens the map's filters (vault: D037). Changes are a draft until the
/// button, which says how many will stand out. Returns the new filter, or
/// null when dismissed.
Future<MapFilter?> showMapFilterSheet(
  BuildContext context, {
  required MapFilter filter,
  required PeopleMap map,
}) => showModalBottomSheet<MapFilter>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  // As on People: the list drives the sheet, so pulling down from its top
  // closes it instead of just scrolling.
  builder: (_) => DraggableScrollableSheet(
    expand: false,
    initialChildSize: MapFilterSheet.maxSize,
    maxChildSize: MapFilterSheet.maxSize,
    minChildSize: MapFilterSheet.closeBelow,
    builder: (_, scrollController) => MapFilterSheet(
      initial: filter,
      map: map,
      scrollController: scrollController,
    ),
  ),
);

class MapFilterSheet extends StatefulWidget {
  const MapFilterSheet({
    required this.initial,
    required this.map,
    required this.scrollController,
    super.key,
  });

  /// Room for the filters, with a strip of the map left to tap away to.
  static const double maxSize = 0.85;

  /// Dragged below this share of the screen, the sheet closes.
  static const double closeBelow = 0.55;

  final MapFilter initial;
  final PeopleMap map;
  final ScrollController scrollController;

  @override
  State<MapFilterSheet> createState() => _MapFilterSheetState();
}

class _MapFilterSheetState extends State<MapFilterSheet> {
  late MapFilter _draft = widget.initial;

  /// The tags people on the map have, by kind, A to Z: no chip that
  /// would match nobody.
  late final Map<TagKind, List<Tag>> _tags = () {
    final byKind = <TagKind, Set<Tag>>{};
    for (final person in widget.map.people) {
      for (final tag in person.person.tags) {
        if (FilterSection.tagKindTitles.containsKey(tag.kind)) {
          (byKind[tag.kind] ??= {}).add(tag);
        }
      }
    }
    return {
      for (final MapEntry(key: kind, value: tags) in byKind.entries)
        kind: tags.toList()
          ..sort(
            (a, b) => a.label.toLowerCase().compareTo(b.label.toLowerCase()),
          ),
    };
  }();

  void _update(MapFilter draft) => setState(() => _draft = draft);

  void _toggleTag(Tag tag) {
    final tags = {..._draft.tags};
    if (!tags.remove(tag)) tags.add(tag);
    _update(_draft.copyWith(tags: tags));
  }

  @override
  Widget build(BuildContext context) {
    final matching = _draft.matchingIn(widget.map);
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
                      'Filter the map',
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
              Text(
                'Everyone else fades, so the map stays where it is.',
                style: context.text.bodySmall?.copyWith(
                  color: context.colors.textSecondary,
                ),
              ),
              for (final MapEntry(key: kind, value: title)
                  in FilterSection.tagKindTitles.entries)
                if (_tags[kind] case final tags? when tags.isNotEmpty)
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
                title: 'Recently seen',
                child: FilterChoices<MapSeenFilter>(
                  labels: MapLabels.seenFilters,
                  selected: _draft.seen,
                  onSelected: (seen) => _update(_draft.copyWith(seen: seen)),
                ),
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
                    : () => _update(const MapFilter()),
                child: const Text('Clear all'),
              ),
              const SizedBox(width: OrbitSpacing.md),
              Expanded(
                child: FilledButton(
                  onPressed: () => Navigator.of(context).pop(_draft),
                  child: Text(
                    MapLabels.filterButton(
                      matching?.length,
                      widget.map.people.length,
                    ),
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
