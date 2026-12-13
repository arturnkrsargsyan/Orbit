import 'package:fpdart/fpdart.dart';
import 'package:orbit_core/src/domain/core/result.dart';
import 'package:orbit_core/src/domain/core/value_objects/local_date.dart';
import 'package:orbit_core/src/domain/core/value_objects/local_moment.dart';
import 'package:orbit_core/src/domain/core/value_objects/score.dart';
import 'package:orbit_core/src/domain/interactions/interaction.dart';
import 'package:orbit_core/src/domain/interactions/interaction_input.dart';

abstract interface class IInteractionRepository {
  /// Interactions whose own local day is within [from]..[to], oldest first.
  Stream<Result<List<Interaction>>> watchDays(LocalDate from, LocalDate to);

  /// Every interaction, oldest first. For insights, which look at all of
  /// it.
  Stream<Result<List<Interaction>>> watchAll();

  /// Everything with [personId], newest first.
  Stream<Result<List<Interaction>>> watchForPerson(String personId);

  Stream<Result<Interaction>> watch(String id);

  /// The latest interaction moment per person ID. People never met are
  /// missing. Feeds the People list.
  Stream<Result<Map<String, LocalMoment>>> watchLastContacts();

  /// The ratings of each person's latest [perPerson] rated interactions,
  /// newest first. Unrated interactions are skipped; people without any
  /// rating are missing. Feeds the People list's "lately" dot.
  Stream<Result<Map<String, List<Score>>>> watchRecentRatings({
    int perPerson = 3,
  });

  /// Saves the interaction, its people, tags and mood after in one
  /// transaction: all or nothing.
  FutureResult<Interaction> create(InteractionInput input);

  /// Removing the mood after only unlinks it; the mood stays.
  FutureResult<Interaction> update(String id, InteractionInput input);

  /// The mood after is kept and unlinked (vault: Mood log).
  FutureResult<Unit> delete(String id);
}
