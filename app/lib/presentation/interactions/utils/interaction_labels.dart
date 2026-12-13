import 'package:material_ui/material_ui.dart';
import 'package:orbit_core/orbit_core.dart';

/// Words and icons for interactions, shared by Today, the person page and
/// the form.
abstract final class InteractionLabels {
  static String type(InteractionType type) => switch (type) {
    InteractionType.inPerson => 'In person',
    InteractionType.call => 'Call',
    InteractionType.message => 'Message',
  };

  static IconData icon(InteractionType type) => switch (type) {
    InteractionType.inPerson => Icons.people_outline,
    InteractionType.call => Icons.call_outlined,
    InteractionType.message => Icons.chat_bubble_outline,
  };

  /// "Ani", "Ani and Ben", "Ani, Ben and Cleo". Past [maxNames] the rest
  /// becomes a count ("Ani, Ben and 3 others"), so a group stays one line.
  static String names(List<String> names, {int maxNames = 3}) {
    if (names.isEmpty) return 'Someone';
    if (names.length == 1) return names.single;
    if (names.length <= maxNames) {
      return '${names.take(names.length - 1).join(', ')} '
          'and ${names.last}';
    }
    final others = names.length - (maxNames - 1);
    return '${names.take(maxNames - 1).join(', ')} and $others others';
  }

  /// A row's title: "Call with Ani", "Met Ani and Ben", "Messages with Ani".
  /// Without [people] (on that person's own page) just the kind: "Call".
  static String title(InteractionType type, List<String> people) {
    if (people.isEmpty) {
      return switch (type) {
        InteractionType.inPerson => 'Met in person',
        InteractionType.call => 'Call',
        InteractionType.message => 'Messages',
      };
    }
    final who = names(people);
    return switch (type) {
      InteractionType.inPerson => 'Met $who',
      InteractionType.call => 'Call with $who',
      InteractionType.message => 'Messages with $who',
    };
  }

  /// The short line under a row's title: "Went 7 of 10 · Mood after 6".
  /// Null when there is neither.
  static String? scores(Interaction interaction) {
    final rating = interaction.rating;
    final mood = interaction.moodAfter;
    final parts = [
      if (rating != null) 'Went ${rating.value} of 10',
      if (mood != null) 'Mood after ${mood.score.value}',
    ];
    return parts.isEmpty ? null : parts.join(' · ');
  }

  /// The one note worth seeing at a glance: what you'd do differently (the
  /// field that matters most), else what went well.
  static String? note(Interaction interaction) {
    final differently = interaction.doDifferently;
    if (differently != null) return 'Next time: $differently';
    final well = interaction.wentWell;
    return well == null ? null : 'Went well: $well';
  }
}
