import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:orbit_core/orbit_core.dart';

part 'sync_preference_holder_cubit.freezed.dart';
part 'sync_preference_holder_state.dart';

/// Holds the phone's choice about syncing on open, for Settings.
@injectable
class SyncPreferenceHolderCubit extends Cubit<SyncPreferenceHolderState> {
  SyncPreferenceHolderCubit(this._settings)
    : super(const SyncPreferenceHolderState());

  final ISettingsRepository _settings;

  /// Loads the saved choice. If reading fails, the default stays.
  Future<void> load() async {
    final result = await _settings.getSyncOnOpen();
    if (isClosed) return;
    result.match(
      (_) => emit(state.copyWith(isLoaded: true)),
      (choice) => emit(state.copyWith(syncOnOpen: choice, isLoaded: true)),
    );
  }

  /// Shows the choice at once, then saves it. A failed save keeps it for
  /// this session; it simply isn't remembered.
  Future<void> choose(SyncOnOpen choice) async {
    emit(state.copyWith(syncOnOpen: choice));
    await _settings.setSyncOnOpen(choice);
  }
}
