import 'dart:async';
import 'dart:developer';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:orbit/application/map/map_layout_runner.dart';
import 'package:orbit_core/orbit_core.dart';

part 'map_watcher_cubit.freezed.dart';
part 'map_watcher_state.dart';

/// The Map tab's people and where they sit, kept up to date as you log
/// (vault: D037 People map as a sky). Building the map and laying it out
/// are in core; this feeds them and runs the layout off the UI thread.
@injectable
class MapWatcherCubit extends Cubit<MapWatcherState> {
  MapWatcherCubit(this._data, this._relations, this._runner, this._clock)
    : super(const MapWatcherState());

  final IInsightDataRepository _data;
  final IRelationRepository _relations;
  final MapLayoutRunner _runner;
  final Clock _clock;
  final List<StreamSubscription<Object>> _subscriptions = [];

  InsightData? _latestData;
  List<Relation>? _latestRelations;

  /// One layout at a time: changes arriving meanwhile (sample data adds
  /// hundreds in a row) wait and are laid out together, newest only.
  bool _building = false;
  bool _changedMeanwhile = false;

  void start() {
    if (_subscriptions.isNotEmpty) return;
    _subscriptions
      ..add(
        _data.watch().listen(
          (result) => result.match(_fail, (data) {
            _latestData = data;
            unawaited(_rebuild());
          }),
        ),
      )
      ..add(
        _relations.watchAll().listen(
          (result) => result.match(_fail, (relations) {
            _latestRelations = relations;
            unawaited(_rebuild());
          }),
        ),
      );
  }

  Future<void> _rebuild() async {
    if (_building) {
      _changedMeanwhile = true;
      return;
    }
    _building = true;
    try {
      do {
        _changedMeanwhile = false;
        final data = _latestData;
        final relations = _latestRelations;
        if (data == null || relations == null || isClosed) return;
        final map = PeopleMap.build(
          data,
          relations,
          today: LocalMoment.now(_clock).date,
        );
        final layout = await _runner.run(map);
        if (isClosed) return;
        // Newer data came in while this one was laid out: skip showing
        // it and lay out the newer one instead.
        if (_changedMeanwhile) continue;
        emit(
          MapWatcherState(status: MapStatus.success, map: map, layout: layout),
        );
      } while (_changedMeanwhile);
    } finally {
      _building = false;
    }
  }

  void _fail(Failure failure) {
    log('MapWatcherCubit: ${failure.message}');
    if (!isClosed) emit(state.copyWith(status: MapStatus.failure));
  }

  @override
  Future<void> close() async {
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    return super.close();
  }
}
