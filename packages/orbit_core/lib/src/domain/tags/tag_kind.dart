/// What a tag labels (vault: D004 Labels as tags with kinds, D029 Feeling
/// tags). Stored by name, so values may be added but never renamed.
enum TagKind {
  /// On a mood entry: tired, anxious, calm.
  mood,

  /// On an interaction: work, birthday, argument.
  interaction,

  /// Next to "what I would do differently": got defensive, interrupted.
  mistake,

  /// What a person is to you: friend, family, colleague.
  role,

  /// What a person is like: direct, ambitious.
  trait,

  /// What a person enjoys: gym, music, skiing. The app calls them interests;
  /// the stored name stays, so existing data needs no change (vault: D052).
  habit,

  /// How you feel about a person: love, admire, trust.
  feeling,

  /// The label of a relation sentence: "Anna is Ben's *teacher*".
  relation,

  /// A circle a person belongs to: LLL, work, gym (vault: D048 People
  /// groups). Each one is an island on the map. Added in schema v2.
  group,

  /// What a person looks like: long hair, tall, glasses (vault: D058).
  /// Added in schema v5.
  appearance,
}
