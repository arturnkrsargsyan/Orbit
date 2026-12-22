import 'dart:async';
import 'dart:typed_data';

import 'package:fpdart/fpdart.dart';
import 'package:orbit_core/src/domain/core/clock.dart';
import 'package:orbit_core/src/domain/core/failure.dart';
import 'package:orbit_core/src/domain/core/result.dart';
import 'package:orbit_core/src/domain/people/i_person_repository.dart';
import 'package:orbit_core/src/domain/people/person.dart';
import 'package:orbit_core/src/domain/people/person_input.dart';
import 'package:orbit_core/src/domain/people/person_photo.dart';
import 'package:orbit_core/src/testing/fake_clock.dart';
import 'package:orbit_core/src/testing/fake_tag_repository.dart';
import 'package:orbit_core/src/testing/fake_watch.dart';

/// An in-memory [IPersonRepository] with the real one's checks (a name,
/// a goal of at least a day, a birthday with day and month). Tag IDs are
/// resolved through [tags].
class FakePersonRepository implements IPersonRepository {
  FakePersonRepository({
    FakeTagRepository? tags,
    Clock? clock,
    List<Person> people = const [],
    Map<String, Uint8List> photos = const {},
  }) : _tags = tags ?? FakeTagRepository(),
       _clock = clock ?? FakeClock(),
       _people = [...people],
       _photos = {
         for (final MapEntry(:key, :value) in photos.entries)
           key: (version: '0', jpeg: value),
       };

  final FakeTagRepository _tags;
  final Clock _clock;
  final List<Person> _people;
  final Map<String, ({String version, Uint8List jpeg})> _photos;
  final _changes = StreamController<void>.broadcast();
  var _nextId = 1;
  var _nextPhotoVersion = 1;

  /// When set, the next write fails with it (and clears it).
  Failure? failNextWrite;

  /// When set, every watch emits it instead of data.
  Failure? failWatch;

  /// Everyone stored, archived included, in creation order.
  List<Person> get people => List.unmodifiable(_people);

  @override
  Stream<Result<List<Person>>> watchAll({bool includeArchived = false}) =>
      fakeWatch(_changes.stream, () {
        return [
          for (final person in _people)
            if (includeArchived || !person.isArchived) person,
        ]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      }, failure: () => failWatch);

  @override
  Stream<Result<Person>> watch(String id) =>
      fakeWatch(_changes.stream, () => _find(id), failure: () => failWatch);

  @override
  FutureResult<Person> create(PersonInput input) async {
    final failure = _takeFailure() ?? _validate(input);
    if (failure != null) return Left(failure);
    final person = _toPerson(
      'person-${_nextId++}',
      input,
      createdAt: _clock.nowUtc(),
    );
    _people.add(person);
    _savePhoto(person.id, input.photo);
    _changes.add(null);
    return Right(person);
  }

  @override
  FutureResult<Person> update(String id, PersonInput input) async {
    final failure = _takeFailure() ?? _validate(input);
    if (failure != null) return Left(failure);
    final index = _people.indexWhere((p) => p.id == id);
    if (index < 0) return Left(NotFoundFailure('No person $id'));
    final old = _people[index];
    final person = _toPerson(
      id,
      input,
      createdAt: old.createdAt,
      archivedAt: old.archivedAt,
    );
    _people[index] = person;
    _savePhoto(id, input.photo);
    _changes.add(null);
    return Right(person);
  }

  @override
  FutureResult<Unit> archive(String id) => _setArchivedAt(id, _clock.nowUtc());

  @override
  FutureResult<Unit> restore(String id) => _setArchivedAt(id, null);

  FutureResult<Unit> _setArchivedAt(String id, DateTime? at) async {
    final failure = _takeFailure();
    if (failure != null) return Left(failure);
    final index = _people.indexWhere((p) => p.id == id);
    if (index < 0) return Left(NotFoundFailure('No person $id'));
    _people[index] = _people[index].copyWith(archivedAt: at);
    _changes.add(null);
    return const Right(unit);
  }

  @override
  Stream<Result<Map<String, String>>> watchPhotoVersions() => fakeWatch(
    _changes.stream,
    () => {
      for (final MapEntry(:key, :value) in _photos.entries) key: value.version,
    },
    failure: () => failWatch,
  );

  @override
  FutureResult<Uint8List> loadPhoto(String personId) async =>
      switch (_photos[personId]) {
        final photo? => Right(photo.jpeg),
        null => Left(NotFoundFailure('No photo of $personId')),
      };

  void _savePhoto(String id, PhotoEdit edit) {
    switch (edit) {
      case PhotoUnchanged():
        break;
      case PhotoSet(:final jpeg):
        _photos[id] = (version: '${_nextPhotoVersion++}', jpeg: jpeg);
      case PhotoRemoved():
        _photos.remove(id);
    }
  }

  Person _find(String id) => _people.firstWhere(
    (p) => p.id == id,
    orElse: () => throw StateError('No person $id'),
  );

  Failure? _validate(PersonInput input) {
    if (input.name.trim().isEmpty) {
      return const ValidationFailure('A person needs a name');
    }
    if (!input.birthday.isEmpty && !input.birthday.hasDayAndMonth) {
      return const ValidationFailure('A birthday needs a day and a month');
    }
    return null;
  }

  Person _toPerson(
    String id,
    PersonInput input, {
    required DateTime createdAt,
    DateTime? archivedAt,
  }) {
    String? clean(String? text) {
      final trimmed = text?.trim();
      return trimmed == null || trimmed.isEmpty ? null : trimmed;
    }

    return Person(
      id: id,
      name: input.name.trim(),
      closeness: input.closeness,
      desiredCloseness: input.desiredCloseness,
      howWeMet: clean(input.howWeMet),
      notes: clean(input.notes),
      birthday: input.birthday,
      metDate: input.metDate,
      createdAt: createdAt,
      archivedAt: archivedAt,
      tags: [
        for (final tagId in input.tagIds) ?_tags.byId(tagId),
      ]..sort((a, b) => a.label.toLowerCase().compareTo(b.label.toLowerCase())),
    );
  }

  Failure? _takeFailure() {
    final failure = failNextWrite;
    failNextWrite = null;
    return failure;
  }

  Future<void> dispose() => _changes.close();
}
