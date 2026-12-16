/// What the phone does about syncing when Orbit opens or comes back.
enum SyncOnOpen {
  /// Syncs with the PC without asking.
  automatically,

  /// Asks first; the default, so a sync never comes as a surprise.
  ask,
}
