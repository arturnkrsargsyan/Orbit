import 'dart:async';
import 'dart:developer';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:orbit_core/orbit_core.dart';

part 'person_relations_watcher_cubit.freezed.dart';
part 'person_relations_watcher_state.dart';

/// A person's connections (either side of the sentence), with everyone's
/// names, for the profile.
@injectable
class PersonRelationsWatcherCubit extends Cubit<PersonRelationsWatcherState> {
  PersonRelationsWatcherCubit(this._relations, this._people)
    : super(const PersonRelationsWatcherState());

  final IRelationRepository _relations;
  final IPersonRepository _people;
  StreamSubscription<Result<List<Relation>>>? _subscription;
  StreamSubscription<Result<List<Person>>>? _peopleSubscription;

  void start(String personId) {
    if (_subscription != null) return;
    _subscription = _relations.watchForPerson(personId).listen((result) {
      if (isClosed) return;
      result.match(
        (failure) {
          log('PersonRelationsWatcherCubit: ${failure.message}');
          emit(state.copyWith(status: PersonRelationsStatus.failure));
        },
        (relations) => emit(
          state.copyWith(
            relations: relations,
            status: PersonRelationsStatus.success,
          ),
        ),
      );
    });
    _peopleSubscription = _people.watchAll(includeArchived: true).listen((
      result,
    ) {
      if (isClosed) return;
      result.match(
        (failure) => log('PersonRelationsWatcherCubit: ${failure.message}'),
        (people) =>
            emit(state.copyWith(people: {for (final p in people) p.id: p})),
      );
    });
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    await _peopleSubscription?.cancel();
    return super.close();
  }
}
