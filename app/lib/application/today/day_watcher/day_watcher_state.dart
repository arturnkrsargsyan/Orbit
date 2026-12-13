part of 'day_watcher_cubit.dart';

enum DayStatus { inProgress, success, failure }

/// One class rather than a union: the day is needed in every status, so the
/// header can show it while the day loads.
@freezed
abstract class DayWatcherState with _$DayWatcherState {
  const factory DayWatcherState({
    /// The day on screen.
    required LocalDate day,

    /// The device's local date right now.
    required LocalDate today,
    @Default(DayStatus.inProgress) DayStatus status,

    /// Oldest first, moods after included (the strip counts them).
    @Default(<MoodEntry>[]) List<MoodEntry> moods,

    /// Oldest first.
    @Default(<Interaction>[]) List<Interaction> interactions,

    /// Everyone, archived included, by id: names for the interaction rows.
    @Default(<String, Person>{}) Map<String, Person> people,

    /// Whether any mood was ever logged. Starts true, so a returning user
    /// never sees the first-day welcome flash.
    @Default(true) bool hasAnyMood,
  }) = _DayWatcherState;

  const DayWatcherState._();

  bool get isToday => day == today;

  bool get isEmpty => moods.isEmpty && interactions.isEmpty;

  /// The timeline's rows, oldest first. A mood after shows inside its
  /// interaction's row rather than as a second row at the same minute
  /// (Stage 05 answers).
  List<DayEntry> get entries {
    final interactionIds = {for (final i in interactions) i.id};
    return [
      for (final mood in moods)
        if (!interactionIds.contains(mood.interactionId)) MoodDayEntry(mood),
      for (final interaction in interactions)
        InteractionDayEntry(
          interaction,
          people: [for (final id in interaction.participantIds) ?people[id]]
            ..sort(
              (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
            ),
        ),
    ]..sort((a, b) => a.moment.compareTo(b.moment));
  }
}

/// One row of Today's timeline.
sealed class DayEntry {
  const DayEntry();

  String get id;
  LocalMoment get moment;
}

final class MoodDayEntry extends DayEntry {
  const MoodDayEntry(this.mood);

  final MoodEntry mood;

  @override
  String get id => mood.id;

  @override
  LocalMoment get moment => mood.moment;
}

final class InteractionDayEntry extends DayEntry {
  const InteractionDayEntry(this.interaction, {required this.people});

  final Interaction interaction;

  /// The people in it, by name. A person deleted from the device is missing.
  final List<Person> people;

  @override
  String get id => interaction.id;

  @override
  LocalMoment get moment => interaction.moment;
}
