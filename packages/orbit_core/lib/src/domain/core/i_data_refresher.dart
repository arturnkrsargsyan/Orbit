/// Makes every open list read the database again. For writes made by
/// another process on this device, which the app's own lists don't see:
/// the home-screen widget saves from a background process (vault: D043).
abstract interface class IDataRefresher {
  void refreshAll();
}
