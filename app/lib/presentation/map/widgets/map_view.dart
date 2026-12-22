import 'dart:async';
import 'dart:math' as math;

import 'package:auto_route/auto_route.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/di/locator.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/router/app_router.gr.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/core/ui/photos/person_photos.dart';
import 'package:orbit/presentation/core/ui/widgets/page_shortcuts.dart';
import 'package:orbit/presentation/map/widgets/map_areas.dart';
import 'package:orbit/presentation/map/widgets/map_camera.dart';
import 'package:orbit/presentation/map/widgets/map_hit_test.dart';
import 'package:orbit/presentation/map/widgets/map_hover_name.dart';
import 'package:orbit/presentation/map/widgets/map_legend.dart';
import 'package:orbit/presentation/map/widgets/map_link_card.dart';
import 'package:orbit/presentation/map/widgets/map_minimap.dart';
import 'package:orbit/presentation/map/widgets/map_painter.dart';
import 'package:orbit/presentation/map/widgets/map_person_card.dart';
import 'package:orbit/presentation/map/widgets/map_photos.dart';
import 'package:orbit/presentation/map/widgets/map_search_sheet.dart';
import 'package:orbit/presentation/map/widgets/map_selection.dart';
import 'package:orbit/presentation/map/widgets/map_stars.dart';
import 'package:orbit/presentation/map/widgets/map_style.dart';
import 'package:orbit/presentation/map/widgets/map_texts.dart';
import 'package:orbit/presentation/map/widgets/map_tools.dart';
import 'package:orbit/presentation/people/widgets/people_header.dart';
import 'package:orbit_core/orbit_core.dart';

/// The map you travel across (vault: D037): drag to move, pinch or scroll
/// to zoom, throw to coast. When people are added or move, their dots
/// slide to their new places instead of jumping.
///
/// Tap a dot for its card, a line for its sentence, empty space to put
/// them away. Search, filters, Add person, the minimap, the legend and Back
/// to me float over the corners.
class MapView extends StatefulWidget {
  const MapView({
    required this.map,
    required this.layout,
    required this.header,
    required this.query,
    required this.onQueryChanged,
    required this.matching,
    required this.activeFilters,
    required this.onOpenFilters,
    required this.onShowEveryone,
    required this.onAddPerson,
    required this.legendOpen,
    required this.onLegendChanged,
    super.key,
  });

  final PeopleMap map;
  final MapLayout layout;

  /// The tab's title row, [PeopleHeader.height] high, drawn over the top of
  /// the map.
  final Widget header;

  /// The search shared with the list.
  final String query;
  final ValueChanged<String> onQueryChanged;

  /// Who the search and filters let stand out; null without any.
  final Set<String>? matching;
  final int activeFilters;
  final VoidCallback onOpenFilters;

  /// Clears the search and the filters.
  final VoidCallback onShowEveryone;
  final VoidCallback onAddPerson;

  /// Null until it's known whether you closed it before.
  final bool? legendOpen;
  final ValueChanged<bool> onLegendChanged;

  @override
  State<MapView> createState() => _MapViewState();
}

class _MapViewState extends State<MapView> with TickerProviderStateMixin {
  /// How long dots take to slide to a new layout.
  static const Duration _settleDuration = Duration(milliseconds: 400);

  /// Zoom change per pixel of mouse-wheel scroll: one notch (about 100
  /// pixels) zooms by about a sixth.
  static const double _wheelZoomRate = 0.0015;

  /// Room kept clear around the people Connections fits on screen, so
  /// their names fit too.
  static const double _fitMargin = 48;

  /// Room the card takes at the bottom (its height and the gap below),
  /// so Connections fits people above it, not under it.
  static const double _cardRoom = 200;

  /// How close Connections and search zoom in: a clear step nearer than
  /// home, not so close that one person fills the screen.
  static const double _closeUpZoom = 1.4;

  /// How much of the background shows at the very top, fading to none
  /// below the title: the sky shows through, the title still reads over
  /// a dot passing under it.
  static const double _headerScrim = 0.7;

  late final MapCamera _camera = MapCamera(vsync: this);
  late final AnimationController _settle = AnimationController(
    vsync: this,
    duration: _settleDuration,
    value: 1,
  );
  late final Listenable _repaint = Listenable.merge([
    _camera,
    _settle,
    _photos,
  ]);
  final MapStars _stars = MapStars.generate();
  final MapPhotos _photos = MapPhotos();

  /// Where dots were when the layout last changed.
  Map<String, MapSpot> _from = const {};
  MapStyle? _style;
  MapTexts? _texts;
  late MapAreas _areas = MapAreas(widget.map);

  late Map<String, MapPerson> _people = _peopleOf(widget.map);
  late Map<String, MapGroup> _groupOf = _groupsOf(widget.map);
  MapSelection _selection = MapSelection.none;

  double _zoomAtStart = MapCamera.homeZoom;

  /// Whether the gesture under way used two fingers: a pinch ends
  /// without a fling.
  bool _pinched = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final style = MapStyle.of(context);
    if (style != _style) {
      _style = style;
      _resetTexts();
    }
    _showPhotos();
  }

  @override
  void didUpdateWidget(MapView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.map != widget.map) {
      _resetTexts();
      _areas = MapAreas(widget.map);
      _people = _peopleOf(widget.map);
      _groupOf = _groupsOf(widget.map);
      _selection = _stillThere(_selection);
      _showPhotos();
    }
    if (oldWidget.layout != widget.layout) {
      _from = {
        for (final person in oldWidget.map.people)
          person.id: _spotIn(oldWidget.layout, person.id),
      };
      _settle.forward(from: 0);
    }
  }

  /// The photos of everyone on the map, archived people left out.
  void _showPhotos() => _photos.show({
    for (final MapEntry(key: id, value: photo) in PersonPhotos.allOf(
      context,
    ).entries)
      if (_people.containsKey(id)) id: photo,
  });

  static Map<String, MapPerson> _peopleOf(PeopleMap map) => {
    for (final person in map.people) person.id: person,
  };

  /// Person id → their group.
  static Map<String, MapGroup> _groupsOf(PeopleMap map) => {
    for (final group in map.groups)
      for (final id in group.personIds) id: group,
  };

  /// [selection] on the new map: someone archived or a deleted line is
  /// let go; an edited line shows its new sentence.
  MapSelection _stillThere(MapSelection selection) {
    final personId = selection.personId;
    if (personId != null && !_people.containsKey(personId)) {
      return MapSelection.none;
    }
    final link = selection.link;
    if (link == null) return selection;
    final now = widget.map.links.where((l) => l.id == link.id).firstOrNull;
    return selection.withLink(now);
  }

  void _resetTexts() {
    _texts?.dispose();
    _texts = MapTexts(widget.map, _style!);
  }

  /// Where [id]'s dot is now while sliding from [_from] to [layout].
  MapSpot _spotIn(MapLayout layout, String id) {
    final to = layout.spots[id]!;
    final from = _from[id];
    if (from == null || _settle.isCompleted) return to;
    final t = Curves.easeOutCubic.transform(_settle.value);
    double lerp(double a, double b) => a + (b - a) * t;
    return MapSpot(
      x: lerp(from.x, to.x),
      y: lerp(from.y, to.y),
      radius: lerp(from.radius, to.radius),
    );
  }

  void _onScaleStart(ScaleStartDetails details) {
    _camera.stop();
    _zoomAtStart = _camera.zoom;
    _pinched = false;
  }

  void _onScaleUpdate(ScaleUpdateDetails details) {
    _camera.panBy(details.focalPointDelta);
    if (details.pointerCount > 1) {
      _pinched = true;
      _camera.zoomTo(
        _zoomAtStart * details.scale,
        focal: details.localFocalPoint,
      );
    }
  }

  void _onScaleEnd(ScaleEndDetails details) {
    if (!_pinched) _camera.fling(details.velocity.pixelsPerSecond);
  }

  void _onTapUp(TapUpDetails details) {
    final focus = _selection.focusId;
    final hit = MapHitTest.at(
      details.localPosition,
      map: widget.map,
      spotOf: (id) => _spotIn(widget.layout, id),
      camera: _camera,
      // With Connections on, only the focused person's lines are lit, so
      // only those take taps.
      lineFilter: focus == null
          ? null
          : (link) => link.fromPersonId == focus || link.toPersonId == focus,
    );
    setState(() {
      switch (hit) {
        case MapHitPerson(:final personId) when _selection.focused:
          _focusOn(personId);
        case MapHitPerson(:final personId):
          _selection = MapSelection(personId: personId);
        case MapHitLink(:final link):
          _selection = _selection.withLink(link);
        // Empty space puts away the top card first: a line's sentence,
        // then the person under it.
        case null when _selection.link != null:
          _selection = _selection.withLink(null);
        case null:
          _selection = MapSelection.none;
      }
    });
  }

  /// Connections on [personId]: they and everyone they're related to fill
  /// the screen above the card. Tapping someone else while it's on hops
  /// the focus to them.
  void _focusOn(String personId) {
    _selection = MapSelection(personId: personId, focused: true);
    final lit = _selection.litIn(widget.map)!;
    Rect? world;
    for (final id in lit) {
      final spot = _spotIn(widget.layout, id);
      final dot = Rect.fromCircle(
        center: Offset(spot.x, spot.y),
        radius: spot.radius,
      );
      world = world?.expandToInclude(dot) ?? dot;
    }
    _camera.fit(
      world!,
      padding: EdgeInsets.fromLTRB(
        _fitMargin,
        _topRoom + _fitMargin,
        _fitMargin,
        _cardRoom,
      ),
      maxZoom: _closeUpZoom,
    );
  }

  /// The status bar and the title.
  double get _headerBottom =>
      MediaQuery.paddingOf(context).top + PeopleHeader.height;

  /// Where the buttons and the minimap start: under the title's row.
  double get _toolsTop => _headerBottom + OrbitSpacing.sm;

  /// What the header and minimap cover at the top.
  double get _topRoom => _toolsTop + MapMinimap.size;

  void _toggleConnections() {
    final personId = _selection.personId!;
    setState(() {
      if (_selection.focused) {
        _selection = MapSelection(personId: personId);
      } else {
        _focusOn(personId);
      }
    });
  }

  Future<void> _search() async {
    final personId = await showMapSearchSheet(
      context,
      people: widget.map.people,
      query: widget.query,
      onQueryChanged: widget.onQueryChanged,
    );
    if (personId == null || !mounted) return;
    // Found: the search is done, and everyone else is back.
    widget.onQueryChanged('');
    final spot = widget.layout.spots[personId]!;
    setState(() => _selection = MapSelection(personId: personId));
    _camera.flyTo(
      Offset(spot.x, spot.y),
      zoom: math.max(_camera.zoom, _closeUpZoom),
    );
  }

  /// The person under the mouse, their full name beside the pointer (D039).
  String? _hoverId;
  Offset _hoverAt = Offset.zero;

  /// Clear of the pointer, so the name doesn't sit under it.
  static const Offset _hoverLabelOffset = Offset(14, -30);

  void _setHover(String? id, [Offset at = Offset.zero]) {
    if (id == _hoverId && (id == null || at == _hoverAt)) return;
    setState(() {
      _hoverId = id;
      _hoverAt = at;
    });
  }

  void _onHover(PointerHoverEvent event) {
    final hit = MapHitTest.at(
      event.localPosition,
      map: widget.map,
      spotOf: (id) => _spotIn(widget.layout, id),
      camera: _camera,
    );
    _setHover(hit is MapHitPerson ? hit.personId : null, event.localPosition);
  }

  Widget? _hoverLabel() {
    final person = _people[_hoverId]?.person;
    if (person == null) return null;
    final at = _hoverAt + _hoverLabelOffset;
    return Positioned(
      left: at.dx,
      top: at.dy,
      child: IgnorePointer(child: MapHoverName(name: person.name)),
    );
  }

  void _onPointerSignal(PointerSignalEvent event) {
    if (event is! PointerScrollEvent) return;
    _camera
      ..stop()
      ..zoomTo(
        _camera.zoom * math.exp(-event.scrollDelta.dy * _wheelZoomRate),
        focal: event.localPosition,
      );
  }

  /// The top card: a line's sentence over the person's card.
  Widget? _card() {
    if (_selection.link case final link?) {
      return MapLinkCard(
        link: link,
        from: _people[link.fromPersonId]!.person,
        to: _people[link.toPersonId]!.person,
        onClose: () => setState(() => _selection = _selection.withLink(null)),
      );
    }
    final person = _people[_selection.personId];
    if (person == null) return null;
    return MapPersonCard(
      person: person,
      group: _groupOf[person.id],
      style: _style!,
      connections: widget.map.linksOf(person.id).length,
      focused: _selection.focused,
      today: LocalMoment.now(Locator.clock).date,
      onOpenProfile: () =>
          context.router.push(PersonRoute(personId: person.id)),
      onConnections: _toggleConnections,
      onClose: () => setState(() => _selection = MapSelection.none),
    );
  }

  @override
  void dispose() {
    _camera.dispose();
    _settle.dispose();
    _texts?.dispose();
    _photos.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.map.people.length;
    final background = context.colors.background;
    return PageShortcuts(
      // Ctrl+F finds someone; Esc closes the card (D039).
      shortcuts: {
        const SingleActivator(LogicalKeyboardKey.keyF, control: true): () =>
            unawaited(_search()),
        const SingleActivator(LogicalKeyboardKey.escape): () {
          if (_selection != MapSelection.none) {
            setState(() => _selection = MapSelection.none);
          }
        },
      },
      child: ClipRect(
        child: LayoutBuilder(
          builder: (context, constraints) {
            _camera.viewSize = constraints.biggest;
            return Stack(
              children: [
                Positioned.fill(
                  child: Listener(
                    onPointerSignal: _onPointerSignal,
                    onPointerHover: _onHover,
                    child: MouseRegion(
                      cursor: _hoverId == null
                          ? MouseCursor.defer
                          : SystemMouseCursors.click,
                      onExit: (_) => _setHover(null),
                      child: GestureDetector(
                        onTapUp: _onTapUp,
                        onScaleStart: _onScaleStart,
                        onScaleUpdate: _onScaleUpdate,
                        onScaleEnd: _onScaleEnd,
                        child: Semantics(
                          label:
                              'Map of $count ${count == 1 ? 'person' : 'people'} '
                              'around you',
                          child: CustomPaint(
                            size: Size.infinite,
                            painter: MapPainter(
                              map: widget.map,
                              layout: widget.layout,
                              spotOf: (id) => _spotIn(widget.layout, id),
                              camera: _camera,
                              style: _style!,
                              texts: _texts!,
                              photos: _photos,
                              areas: _areas,
                              stars: _stars,
                              selection: _selection,
                              matching: widget.matching,
                              repaint: _repaint,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                ?_hoverLabel(),
                Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  height: _headerBottom,
                  // Only shade: drags over it still move the map.
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            background.withValues(alpha: _headerScrim),
                            background.withValues(alpha: 0),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  top: MediaQuery.paddingOf(context).top,
                  child: widget.header,
                ),
                Positioned(
                  left: OrbitSpacing.lg,
                  // Clear of the minimap on the right.
                  right: OrbitSpacing.lg * 2 + MapMinimap.size,
                  top: _toolsTop,
                  child: MapTools(
                    query: widget.query,
                    matching: widget.matching?.length,
                    total: count,
                    activeFilters: widget.activeFilters,
                    onSearch: _search,
                    onOpenFilters: widget.onOpenFilters,
                    onAddPerson: widget.onAddPerson,
                    onShowEveryone: widget.onShowEveryone,
                  ),
                ),
                Positioned(
                  right: OrbitSpacing.lg,
                  top: _toolsTop,
                  child: MapMinimap(
                    map: widget.map,
                    layout: widget.layout,
                    camera: _camera,
                    style: _style!,
                    matching: widget.matching,
                  ),
                ),
                Positioned(
                  left: OrbitSpacing.lg,
                  right: OrbitSpacing.lg,
                  bottom: OrbitSpacing.lg,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: Align(
                              alignment: Alignment.bottomLeft,
                              heightFactor: 1,
                              // An open card says it all in words, and needs
                              // the room.
                              child: switch (widget.legendOpen) {
                                final open? when _selection.isEmpty =>
                                  MapLegend(
                                    style: _style!,
                                    open: open,
                                    onChanged: widget.onLegendChanged,
                                  ),
                                _ => null,
                              },
                            ),
                          ),
                          const SizedBox(width: OrbitSpacing.sm),
                          IconButton.filledTonal(
                            tooltip: 'Back to me',
                            icon: const Icon(Icons.my_location),
                            onPressed: () => _camera.flyTo(
                              Offset.zero,
                              zoom: MapCamera.homeZoom,
                            ),
                          ),
                        ],
                      ),
                      if (_card() case final card?) ...[
                        const SizedBox(height: OrbitSpacing.sm),
                        card,
                      ],
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
