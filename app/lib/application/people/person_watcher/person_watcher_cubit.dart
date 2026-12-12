import 'dart:async';
import 'dart:developer';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:orbit_core/orbit_core.dart';

part 'person_watcher_cubit.freezed.dart';
part 'person_watcher_state.dart';

/// One person, kept up to date while their page is open (an edit or an
/// archive shows at once).
@injectable
class PersonWatcherCubit extends Cubit<PersonWatcherState> {
  PersonWatcherCubit(this._people) : super(const PersonWatcherState.initial());

  final IPersonRepository _people;
  StreamSubscription<Result<Person>>? _subscription;

  void start(String personId) {
    if (_subscription != null) return;
    emit(const PersonWatcherState.inProgress());
    _subscription = _people.watch(personId).listen((result) {
      if (isClosed) return;
      result.match((failure) {
        log('PersonWatcherCubit: ${failure.message}');
        emit(const PersonWatcherState.failure());
      }, (person) => emit(PersonWatcherState.success(person: person)));
    });
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
