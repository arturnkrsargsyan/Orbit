import 'dart:async';

import 'package:fpdart/fpdart.dart';
import 'package:orbit_core/src/domain/core/failure.dart';
import 'package:orbit_core/src/domain/core/result.dart';
import 'package:orbit_core/src/domain/core/value_objects/local_date.dart';
import 'package:orbit_core/src/domain/core/value_objects/local_moment.dart';
import 'package:orbit_core/src/domain/moods/i_mood_repository.dart';
import 'package:orbit_core/src/domain/moods/mood_entry.dart';
import 'package:orbit_core/src/domain/moods/mood_input.dart';
import 'package:orbit_core/src/testing/fake_tag_repository.dart';

/// An in-memory [IMoodRepository]. Tag IDs are resolved through [tags].
class FakeMoodRepository implements IMoodRepository {
  FakeMoodRepository({
    FakeTagRepository? tags,
    List<MoodEntry> entries = const [],
  }) : _tags = tags ?? FakeTagRepository(),
       _entries = [...entries];

  final FakeTagRepository _tags;
  final List<MoodEntry> _entries;
  final _changes = StreamController<void>.broadcast();
  var _nextId = 1;

  /// When set, the next write fails with it (and clears it).
  Failure? failNextWrite;

  /// When set, every watch emits it instead of data.
  Failure? failWatch;

  /// Every stored mood, in creation order.
  List<MoodEntry> get entries => List.unmodifiable(_entries);

  /// Fires after every change, for fakes built on top of this one.
  Stream<void> get changes => _changes.stream;

  /// The "mood after" of [interactionId], as the interaction fake saves it:
  /// updates [existingId] in place, or adds a new linked mood.
  MoodEntry saveLinked({
    required MoodInput input,
    required String interactionId,
    String? existingId,
  }) {
    final index = existingId == null
        ? -1
        : _entries.indexWhere((e) => e.id == existingId);
    final id = index < 0 ? 'mood-${_nextId++}' : existingId!;
    final entry = _toEntry(id, input, interactionId: interactionId);
    index < 0 ? _entries.add(entry) : _entries[index] = entry;
    _changes.add(null);
    return entry;
  }

  /// Makes a mood logged on its own [interactionId]'s mood after, moved to
  /// its [moment] (vault: D052).
  void link(String moodId, String interactionId, LocalMoment moment) {
    final index = _entries.indexWhere((e) => e.id == moodId);
    _entries[index] = _entries[index].copyWith(
      interactionId: interactionId,
      moment: moment,
    );
    _changes.add(null);
  }

  /// Keeps [interactionId]'s mood after but unlinks it (vault: Mood log).
  void unlinkFrom(String interactionId) {
    for (var i = 0; i < _entries.length; i++) {
      if (_entries[i].interactionId == interactionId) {
        _entries[i] = _entries[i].copyWith(interactionId: null);
      }
    }
    _changes.add(null);
  }

  @override
  Stream<Result<List<MoodEntry>>> watchDays(LocalDate from, LocalDate to) =>
      _watch(() {
        final inRange =
            _entries
                .where(
                  (e) =>
                      !e.moment.date.isBefore(from) &&
                      !e.moment.date.isAfter(to),
                )
                .toList()
              ..sort((a, b) => a.moment.compareTo(b.moment));
        return inRange;
      });

  @override
  Stream<Result<List<MoodEntry>>> watchAll() =>
      _watch(() => [..._entries]..sort((a, b) => a.moment.compareTo(b.moment)));

  @override
  Stream<Result<MoodEntry>> watch(String id) => _watch(
    () => _entries.firstWhere(
      (e) => e.id == id,
      orElse: () => throw StateError('No mood $id'),
    ),
  );

  @override
  Stream<Result<bool>> watchHasAny() => _watch(() => _entries.isNotEmpty);

  @override
  Stream<Result<MoodEntry?>> watchLatest() => _watch(
    () => ([
      ..._entries,
    ]..sort((a, b) => a.moment.compareTo(b.moment))).lastOrNull,
  );

  @override
  FutureResult<MoodEntry> create(MoodInput input) async {
    final failure = _takeFailure();
    if (failure != null) return Left(failure);
    final entry = _toEntry('mood-${_nextId++}', input);
    _entries.add(entry);
    _changes.add(null);
    return Right(entry);
  }

  @override
  FutureResult<MoodEntry> update(String id, MoodInput input) async {
    final failure = _takeFailure();
    if (failure != null) return Left(failure);
    final index = _entries.indexWhere((e) => e.id == id);
    if (index < 0) return Left(NotFoundFailure('No mood $id'));
    final entry = _toEntry(
      id,
      input,
      interactionId: _entries[index].interactionId,
    );
    _entries[index] = entry;
    _changes.add(null);
    return Right(entry);
  }

  @override
  FutureResult<Unit> delete(String id) async {
    final failure = _takeFailure();
    if (failure != null) return Left(failure);
    final before = _entries.length;
    _entries.removeWhere((e) => e.id == id);
    if (_entries.length == before) return Left(NotFoundFailure('No mood $id'));
    _changes.add(null);
    return const Right(unit);
  }

  MoodEntry _toEntry(String id, MoodInput input, {String? interactionId}) {
    final note = input.note?.trim();
    return MoodEntry(
      id: id,
      moment: input.moment,
      score: input.score,
      note: note == null || note.isEmpty ? null : note,
      tags: [
        for (final tagId in input.tagIds) ?_tags.byId(tagId),
      ]..sort((a, b) => a.label.toLowerCase().compareTo(b.label.toLowerCase())),
      interactionId: interactionId,
    );
  }

  Failure? _takeFailure() {
    final failure = failNextWrite;
    failNextWrite = null;
    return failure;
  }

  /// A controller, not `async*`: cancelling must complete (see `watchLoad`).
  Stream<Result<T>> _watch<T>(T Function() read) {
    Result<T> load() {
      final failure = failWatch;
      if (failure != null) return Left(failure);
      try {
        return Right(read());
      } on StateError catch (error) {
        return Left(NotFoundFailure(error.message));
      }
    }

    late final StreamController<Result<T>> controller;
    StreamSubscription<void>? changes;
    controller = StreamController<Result<T>>(
      onListen: () {
        changes = _changes.stream.listen((_) => controller.add(load()));
        controller.add(load());
      },
      onCancel: () async {
        await changes?.cancel();
        await controller.close();
      },
    );
    return controller.stream;
  }

  Future<void> dispose() => _changes.close();
}
