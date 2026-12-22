import 'package:orbit/application/tags/tag_list_holder/tag_list_holder_cubit.dart';
import 'package:orbit_core/orbit_core.dart';

/// Words for each kind of tag in Settings → Tags (vault: D049), named as
/// the forms name them.
abstract final class TagKindLabels {
  /// The kinds by where they're used, in the order Settings lists them.
  static const sections = [
    (
      'People',
      [
        TagKind.group,
        TagKind.role,
        TagKind.feeling,
        TagKind.trait,
        TagKind.habit,
        TagKind.appearance,
      ],
    ),
    ('Moods', [TagKind.mood]),
    ('Interactions', [TagKind.interaction, TagKind.mistake]),
    ('Connections', [TagKind.relation]),
  ];

  static String title(TagKind kind) => switch (kind) {
    TagKind.group => 'Groups',
    TagKind.role => 'Roles',
    TagKind.feeling => 'How you feel',
    TagKind.trait => 'Traits',
    // Stored as "habit"; what someone enjoys says more (vault: D052).
    TagKind.habit => 'Interests',
    TagKind.appearance => 'Appearance',
    TagKind.mood => 'Mood tags',
    TagKind.interaction => 'Interaction tags',
    TagKind.mistake => 'Mistakes',
    TagKind.relation => 'Connection labels',
  };

  /// What a tag of [kind] answers.
  static String question(TagKind kind) => switch (kind) {
    TagKind.group => 'Where do I know them from?',
    TagKind.role => 'What are they to me?',
    TagKind.feeling => 'What do I feel around them?',
    TagKind.trait => 'What are they like?',
    TagKind.habit => 'What do they enjoy?',
    TagKind.appearance => 'What do they look like?',
    TagKind.mood => 'How did I feel?',
    TagKind.interaction => 'What was it about?',
    TagKind.mistake => 'What would I do differently?',
    // The switch in each row needs its why (vault: D050).
    TagKind.relation =>
      'How do two people know each other? Turn on both ways for labels '
          'like friend: “Sona and Narek are friends”.',
  };

  /// The add button and the add dialog's title.
  static String add(TagKind kind) => switch (kind) {
    TagKind.group => 'Add group',
    TagKind.role => 'Add role',
    TagKind.feeling => 'Add feeling',
    TagKind.trait => 'Add trait',
    TagKind.habit => 'Add interest',
    TagKind.appearance => 'Add look',
    TagKind.mood => 'Add mood tag',
    TagKind.interaction => 'Add tag',
    TagKind.mistake => 'Add mistake',
    TagKind.relation => 'Add label',
  };

  static String hint(TagKind kind) => switch (kind) {
    TagKind.group => 'LLL, work, gym…',
    TagKind.role => 'Friend, family, colleague…',
    TagKind.feeling => 'Love, admire, trust…',
    TagKind.trait => 'Kind, funny, stubborn, often stressed…',
    TagKind.habit => 'Gym, music, skiing…',
    TagKind.appearance => 'Long hair, tall, glasses…',
    TagKind.mood => 'Tired, anxious, calm…',
    TagKind.interaction => 'Deep talk, argument, work…',
    TagKind.mistake => 'Got defensive, interrupted…',
    TagKind.relation => 'Teacher, cousin, boss…',
  };

  /// What removing a tag of [kind] takes it off.
  static String removes(TagKind kind) => switch (kind) {
    TagKind.group ||
    TagKind.role ||
    TagKind.feeling ||
    TagKind.trait ||
    TagKind.habit ||
    TagKind.appearance => 'It comes off everyone who has it.',
    TagKind.mood => 'It comes off every mood that has it.',
    TagKind.interaction ||
    TagKind.mistake => 'It comes off every interaction that has it.',
    TagKind.relation => 'Only labels no connection uses can go.',
  };

  /// "None", "4".
  static String count(int count) => count == 0 ? 'None' : '$count';

  static String problem(TagListProblem problem) => switch (problem) {
    TagListProblem.couldNotSave => 'Couldn’t save that. Please try again.',
    TagListProblem.alreadyExists => 'There’s already a tag with that name',
    TagListProblem.usedByConnections =>
      'Connections use this label: change or remove them first',
  };
}
