import 'dart:async';
import 'dart:developer';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:orbit_core/orbit_core.dart';

part 'person_interactions_watcher_cubit.freezed.dart';
part 'person_interactions_watcher_state.dart';

/// One person's interactions, newest first, with everyone's names (an
/// interaction can include other people too). For the person page.
@injectable
class PersonInteractionsWatcherCubit
    extends Cubit<PersonInteractionsWatcherState> {
  PersonInteractionsWatcherCubit(this._interactions, this._people)
    : super(const PersonInteractionsWatcherState());

  final IInteractionRepository _interactions;
  final IPersonRepository _people;
  StreamSubscription<Result<List<Interaction>>>? _subscription;
  StreamSubscription<Result<List<Person>>>? _peopleSubscription;

  void start(String personId) {
    if (_subscription != null) return;
    _subscription = _interactions.watchForPerson(personId).listen((result) {
      if (isClosed) return;
      result.match(
        (failure) {
          log('PersonInteractionsWatcherCubit: ${failure.message}');
          emit(state.copyWith(status: PersonInteractionsStatus.failure));
        },
        (interactions) => emit(
          state.copyWith(
            interactions: interactions,
            status: PersonInteractionsStatus.success,
          ),
        ),
      );
    });
    _peopleSubscription = _people.watchAll(includeArchived: true).listen((
      result,
    ) {
      if (isClosed) return;
      result.match(
        (failure) => log('PersonInteractionsWatcherCubit: ${failure.message}'),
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
