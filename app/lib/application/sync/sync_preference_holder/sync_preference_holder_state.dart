part of 'sync_preference_holder_cubit.dart';

@freezed
abstract class SyncPreferenceHolderState with _$SyncPreferenceHolderState {
  const factory SyncPreferenceHolderState({
    @Default(SyncOnOpen.ask) SyncOnOpen syncOnOpen,

    /// Until loaded, the switch isn't shown, so it never flips on screen.
    @Default(false) bool isLoaded,
  }) = _SyncPreferenceHolderState;
}
