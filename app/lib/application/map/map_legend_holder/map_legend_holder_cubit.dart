import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:orbit_core/orbit_core.dart';

/// Whether the map's legend is open (vault: D055), remembered on this
/// device. Null until the saved choice is read, so a closed legend doesn't
/// flash open first.
@injectable
class MapLegendHolderCubit extends Cubit<bool?> {
  MapLegendHolderCubit(this._settings) : super(null);

  final ISettingsRepository _settings;

  /// If reading fails the legend is open, as the first time.
  Future<void> load() async {
    final open = (await _settings.getMapLegendOpen()).getOrElse((_) => true);
    if (!isClosed) emit(open);
  }

  /// Shows the choice at once, then saves it. A failed save keeps it for
  /// this session; it simply isn't remembered.
  Future<void> setOpen({required bool open}) async {
    emit(open);
    await _settings.setMapLegendOpen(open: open);
  }
}
