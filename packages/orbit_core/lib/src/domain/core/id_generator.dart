/// Makes new record IDs.
abstract interface class IdGenerator {
  /// A new unique ID. Time-ordered: later IDs sort after earlier ones.
  String newId();
}
