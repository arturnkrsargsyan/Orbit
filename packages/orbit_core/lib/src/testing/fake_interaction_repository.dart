import 'dart:async';

import 'package:fpdart/fpdart.dart';
import 'package:orbit_core/src/domain/core/failure.dart';
import 'package:orbit_core/src/domain/core/result.dart';
import 'package:orbit_core/src/domain/core/value_objects/local_date.dart';
import 'package:orbit_core/src/domain/core/value_objects/local_moment.dart';
import 'package:orbit_core/src/domain/core/value_objects/score.dart';
import 'package:orbit_core/src/domain/interactions/i_interaction_repository.dart';
import 'package:orbit_core/src/domain/interactions/interaction.dart';
import 'package:orbit_core/src/domain/interactions/interaction_input.dart';
import 'package:orbit_core/src/domain/moods/mood_entry.dart';
import 'package:orbit_core/src/domain/moods/mood_input.dart';
import 'package:orbit_core/src/testing/fake_mood_repository.dart';
import 'package:orbit_core/src/testing/fake_tag_repository.dart';
import 'package:orbit_core/src/testing/fake_watch.dart';

/// An in-memory [IInteractionRepository]. Tags resolve through [tags]; the
/// "mood after" is a linked mood in [moods], as in the real app.
///
/// [setLastContact] adds a contact without an interaction, for tests that
/// only need the People list.
class FakeInteractionRepository implements IInteractionRepository {
  FakeInteractionRepository({
    FakeTagRepository? tags,
    FakeMoodRepository? moods,
    Map<String, LocalMoment> lastContacts = const {},
  }) : _tags = tags ?? FakeTagRepository(),
       _moods = moods ?? FakeMoodRepository(tags: tags),
       _manualContacts = {...lastContacts} {
    // Mood edits change an interaction's mood after, so they count too.
    _moodChanges = _moods.changes.listen((_) => _changes.add(null));
  }

  final FakeTagRepository _tags;
  final FakeMoodRepository _moods;
  final Map<String, LocalMoment> _manualContacts;
  final List<Interaction> _interactions = [];
  final _changes = StreamController<void>.broadcast();
  late final StreamSubscription<void> _moodChanges;
  var _nextId = 1;

  /// When set, the next write fails with it (and clears it).
  Failure? failNextWrite;

  /// When set, every watch emits it instead of data.
  Failure? failWatch;

  /// Every stored interaction (moods after resolved), in creation order.
  List<Interaction> get interactions => [
    for (final interaction in _interactions) _withMood(interaction),
  ];

  void setLastContact(String personId, LocalMoment moment) {
    _manualContacts[personId] = moment;
    _changes.add(null);
  }

  @override
  Stream<Result<List<Interaction>>> watchDays(LocalDate from, LocalDate to) =>
      _watch(
        () => [
          for (final i in interactions)
            if (!i.moment.date.isBefore(from) && !i.moment.date.isAfter(to)) i,
        ]..sort((a, b) => a.moment.compareTo(b.moment)),
      );

  @override
  Stream<Result<List<Interaction>>> watchAll() => _watch(
    () => [...interactions]..sort((a, b) => a.moment.compareTo(b.moment)),
  );

  @override
  Stream<Result<List<Interaction>>> watchForPerson(String personId) => _watch(
    () => [
      for (final i in interactions)
        if (i.participantIds.contains(personId)) i,
    ]..sort((a, b) => b.moment.compareTo(a.moment)),
  );

  @override
  Stream<Result<Interaction>> watch(String id) => _watch(
    () => interactions.firstWhere(
      (i) => i.id == id,
      orElse: () => throw StateError('No interaction $id'),
    ),
  );

  @override
  Stream<Result<Map<String, LocalMoment>>> watchLastContacts() => _watch(() {
    final last = {..._manualContacts};
    for (final interaction in _interactions) {
      for (final personId in interaction.participantIds) {
        final known = last[personId];
        if (known == null || interaction.moment.compareTo(known) > 0) {
          last[personId] = interaction.moment;
        }
      }
    }
    return last;
  });

  @override
  Stream<Result<Map<String, List<Score>>>> watchRecentRatings({
    int perPerson = 3,
  }) => _watch(() {
    final newestFirst = [..._interactions]
      ..sort((a, b) => b.moment.compareTo(a.moment));
    final ratings = <String, List<Score>>{};
    for (final interaction in newestFirst) {
      final rating = interaction.rating;
      if (rating == null) continue;
      for (final personId in interaction.participantIds) {
        final list = ratings[personId] ??= [];
        if (list.length < perPerson) list.add(rating);
      }
    }
    return ratings;
  });

  @override
  FutureResult<Interaction> create(InteractionInput input) async {
    final failure = _takeFailure() ?? _validate(input);
    if (failure != null) return Left(failure);
    final interaction = _toInteraction('interaction-${_nextId++}', input);
    _interactions.add(interaction);
    _saveMoodAfter(interaction.id, input);
    _changes.add(null);
    return Right(_withMood(interaction));
  }

  @override
  FutureResult<Interaction> update(String id, InteractionInput input) async {
    final failure = _takeFailure() ?? _validate(input);
    if (failure != null) return Left(failure);
    final index = _interactions.indexWhere((i) => i.id == id);
    if (index < 0) return Left(NotFoundFailure('No interaction $id'));
    _interactions[index] = _toInteraction(id, input);
    _saveMoodAfter(id, input);
    _changes.add(null);
    return Right(_withMood(_interactions[index]));
  }

  @override
  FutureResult<Unit> delete(String id) async {
    final failure = _takeFailure();
    if (failure != null) return Left(failure);
    final before = _interactions.length;
    _interactions.removeWhere((i) => i.id == id);
    if (_interactions.length == before) {
      return Left(NotFoundFailure('No interaction $id'));
    }
    _moods.unlinkFrom(id);
    _changes.add(null);
    return const Right(unit);
  }

  Failure? _validate(InteractionInput input) {
    if (input.participantIds.isEmpty) {
      return const ValidationFailure('Pick at least one person');
    }
    if (input.moodAfter case ExistingMoodAfter(:final moodId)) {
      final exists = _moods.entries.any((m) => m.id == moodId);
      if (!exists) return NotFoundFailure('No mood $moodId');
    }
    return null;
  }

  /// Removing the mood after only unlinks it; changing it edits the same
  /// mood (like the real repository).
  void _saveMoodAfter(String interactionId, InteractionInput input) {
    final existing = _linkedMood(interactionId);
    switch (input.moodAfter) {
      case null:
        if (existing != null) _moods.unlinkFrom(interactionId);
      case WrittenMoodAfter(:final score, :final note, :final tagIds):
        _moods.saveLinked(
          existingId: existing?.id,
          interactionId: interactionId,
          input: MoodInput(
            moment: input.moment,
            score: score,
            note: note,
            tagIds: tagIds,
          ),
        );
      case ExistingMoodAfter(:final moodId):
        if (existing != null) _moods.unlinkFrom(interactionId);
        _moods.link(moodId, interactionId, input.moment);
    }
  }

  Interaction _withMood(Interaction interaction) =>
      interaction.copyWith(moodAfter: _linkedMood(interaction.id));

  MoodEntry? _linkedMood(String interactionId) =>
      _moods.entries.where((m) => m.interactionId == interactionId).firstOrNull;

  Interaction _toInteraction(String id, InteractionInput input) {
    String? clean(String? text) {
      final trimmed = text?.trim();
      return trimmed == null || trimmed.isEmpty ? null : trimmed;
    }

    return Interaction(
      id: id,
      moment: input.moment,
      type: input.type,
      participantIds: input.participantIds,
      rating: input.rating,
      wentWell: clean(input.wentWell),
      doDifferently: clean(input.doDifferently),
      tags: [
        for (final tagId in input.tagIds) ?_tags.byId(tagId),
      ]..sort((a, b) => a.label.toLowerCase().compareTo(b.label.toLowerCase())),
    );
  }

  Stream<Result<T>> _watch<T>(T Function() read) =>
      fakeWatch(_changes.stream, read, failure: () => failWatch);

  Failure? _takeFailure() {
    final failure = failNextWrite;
    failNextWrite = null;
    return failure;
  }

  Future<void> dispose() async {
    await _moodChanges.cancel();
    await _changes.close();
  }
}
