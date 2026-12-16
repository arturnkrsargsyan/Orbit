/// Why an operation failed.
///
/// Sealed, so `switch` over a failure must handle every kind. New kinds are
/// added here as later stages need them.
sealed class Failure {
  const Failure(this.message);

  /// A short, developer-facing description. Screens decide what to show.
  final String message;

  @override
  String toString() => '$runtimeType($message)';
}

/// Something went wrong that the app didn't expect (a bug or an I/O error).
final class UnexpectedFailure extends Failure {
  const UnexpectedFailure(super.message, {this.cause, this.stackTrace});

  final Object? cause;
  final StackTrace? stackTrace;
}

/// The requested record doesn't exist (or was deleted).
final class NotFoundFailure extends Failure {
  const NotFoundFailure(super.message);
}

/// The input breaks a rule, e.g. a score outside 1–10.
final class ValidationFailure extends Failure {
  const ValidationFailure(super.message);
}

/// The backup is protected and no password was given: ask for it.
final class PasswordNeededFailure extends Failure {
  const PasswordNeededFailure() : super('The backup is protected');
}

/// The password doesn't open the backup.
final class WrongPasswordFailure extends Failure {
  const WrongPasswordFailure() : super('Wrong password for the backup');
}

/// The file isn't an Orbit backup, is damaged, or was made by a newer
/// Orbit than this one.
final class InvalidBackupFailure extends Failure {
  const InvalidBackupFailure(super.message, {this.fromNewerApp = false});

  /// Made by a newer Orbit: updating the app will open it.
  final bool fromNewerApp;
}

/// Why two devices won't sync, so neither is harmed (vault: D040).
enum SyncRefusal {
  /// This device runs an older Orbit than the peer.
  updateThisDevice,

  /// The peer runs an older Orbit than this device.
  updatePeer,

  /// The two clocks are too far apart to tell which edit is newer.
  clocksApart,
}

/// The devices can't sync until [refusal] is put right.
final class SyncRefusedFailure extends Failure {
  SyncRefusedFailure(this.refusal, {required this.peerName})
    : super(switch (refusal) {
        SyncRefusal.updateThisDevice => 'Update Orbit on this device',
        SyncRefusal.updatePeer => 'Update Orbit on $peerName',
        SyncRefusal.clocksApart =>
          'Check the date and time on this device and $peerName',
      });

  final SyncRefusal refusal;
  final String peerName;
}

/// What a peer sent can't be used: cut short, malformed, or records that
/// don't fit together. Nothing of it was saved.
final class SyncDataFailure extends Failure {
  const SyncDataFailure(super.message);
}
