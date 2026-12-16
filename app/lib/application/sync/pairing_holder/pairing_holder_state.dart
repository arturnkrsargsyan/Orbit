part of 'pairing_holder_cubit.dart';

@freezed
sealed class PairingHolderState with _$PairingHolderState {
  const factory PairingHolderState.loading() = _Loading;

  /// [code] for the QR, working until [expiresAt] (UTC).
  const factory PairingHolderState.ready({
    required PairingCode code,
    required DateTime expiresAt,
  }) = _Ready;

  /// The phone called [phoneName] used the code.
  const factory PairingHolderState.paired(String phoneName) = _Paired;
  const factory PairingHolderState.failure() = _Failure;
}
