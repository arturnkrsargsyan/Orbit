/// How the People list is ordered. Saved per device, so the list opens the
/// way it was left (vault: Stage 04 answers).
enum PeopleSort {
  /// A to Z.
  name,

  /// Closest first.
  closeness,

  /// Most recently contacted first; people never contacted last.
  lastContact,
}
