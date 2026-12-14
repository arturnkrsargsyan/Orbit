part of 'map_watcher_cubit.dart';

enum MapStatus { inProgress, success, failure }

@freezed
abstract class MapWatcherState with _$MapWatcherState {
  const factory MapWatcherState({
    @Default(MapStatus.inProgress) MapStatus status,

    /// Always laid out by [layout]: the two arrive together.
    PeopleMap? map,
    MapLayout? layout,
  }) = _MapWatcherState;
}
