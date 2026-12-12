import 'dart:async';

import 'package:fpdart/fpdart.dart';
import 'package:orbit_core/src/domain/core/result.dart';
import 'package:orbit_core/src/domain/core/value_objects/local_date.dart';
import 'package:orbit_core/src/domain/core/value_objects/local_moment.dart';
import 'package:orbit_core/src/domain/interactions/i_interaction_repository.dart';
import 'package:orbit_core/src/domain/interactions/interaction.dart';
import 'package:orbit_core/src/domain/interactions/interaction_input.dart';
import 'package:orbit_core/src/testing/fake_watch.dart';

/// An in-memory [IInteractionRepository], for now only as far as the People
/// list needs: last contacts, set directly with [setLastContact]. Logging
/// interactions arrives in Stage 05, and the rest of this fake with it.
class FakeInteractionRepository implements IInteractionRepository {
  FakeInteractionRepository({Map<String, LocalMoment> lastContacts = const {}})
    : _lastContacts = {...lastContacts};

  final Map<String, LocalMoment> _lastContacts;
  final _changes = StreamController<void>.broadcast();

  void setLastContact(String personId, LocalMoment moment) {
    _lastContacts[personId] = moment;
    _changes.add(null);
  }

  @override
  Stream<Result<Map<String, LocalMoment>>> watchLastContacts() =>
      fakeWatch(_changes.stream, () => Map.unmodifiable(_lastContacts));

  @override
  Stream<Result<List<Interaction>>> watchDays(LocalDate from, LocalDate to) =>
      throw UnimplementedError('Comes with Stage 05');

  @override
  Stream<Result<List<Interaction>>> watchForPerson(String personId) =>
      throw UnimplementedError('Comes with Stage 05');

  @override
  Stream<Result<Interaction>> watch(String id) =>
      throw UnimplementedError('Comes with Stage 05');

  @override
  FutureResult<Interaction> create(InteractionInput input) =>
      throw UnimplementedError('Comes with Stage 05');

  @override
  FutureResult<Interaction> update(String id, InteractionInput input) =>
      throw UnimplementedError('Comes with Stage 05');

  @override
  FutureResult<Unit> delete(String id) =>
      throw UnimplementedError('Comes with Stage 05');

  Future<void> dispose() => _changes.close();
}
