/// Which side of sync this device plays (vault: D041).
enum SyncRole {
  /// A PC: listens and shows pairing codes.
  host,

  /// A phone: scans a code and connects.
  client,
}

/// This device as sync sees it. Behind an interface, so tests need no
/// plugins.
abstract interface class SyncDevice {
  SyncRole get role;

  /// What other devices call this one: the computer's name on a PC, the
  /// model on a phone (vault: D041).
  Future<String> name();
}
