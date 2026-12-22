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

/// That connection is already there: the same sentence, or the reverse
/// of a label that goes both ways (vault: D050).
final class DuplicateRelationFailure extends Failure {
  const DuplicateRelationFailure() : super('Already connected this way');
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

/// What went wrong reaching a paired device (vault: D041).
enum SyncConnectionProblem {
  /// This phone isn't paired with a PC yet.
  notPaired,

  /// Nothing answered: Orbit closed on the PC, or another network.
  unreachable,

  /// The connection dropped part way; nothing half-done was saved.
  lost,

  /// Something answered but isn't the paired device (its certificate or
  /// ID doesn't match).
  wrongDevice,

  /// The PC no longer knows this phone (it was forgotten there).
  forgotten,

  /// The pairing code was wrong, used, or older than its few minutes.
  codeExpired,
}

/// Syncing over the network didn't happen; [problem] says why.
final class SyncConnectionFailure extends Failure {
  SyncConnectionFailure(this.problem, {this.peerName})
    : super(switch (problem) {
        SyncConnectionProblem.notPaired => 'Pair with your PC first',
        SyncConnectionProblem.unreachable =>
          'Can’t find ${peerName ?? 'your PC'}. Is Orbit open on it, '
              'on the same Wi-Fi?',
        SyncConnectionProblem.lost =>
          'The connection to ${peerName ?? 'the other device'} dropped. '
              'Try again.',
        SyncConnectionProblem.wrongDevice =>
          'That isn’t ${peerName ?? 'the paired device'}. Pair again.',
        SyncConnectionProblem.forgotten =>
          '${peerName ?? 'Your PC'} has forgotten this phone. Pair again.',
        SyncConnectionProblem.codeExpired =>
          'That code has expired. Show a new one on the PC.',
      });

  final SyncConnectionProblem problem;
  final String? peerName;
}
