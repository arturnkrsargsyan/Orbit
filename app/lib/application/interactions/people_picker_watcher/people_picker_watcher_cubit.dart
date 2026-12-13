import 'dart:async';
import 'dart:developer';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:orbit_core/orbit_core.dart';

part 'people_picker_watcher_cubit.freezed.dart';
part 'people_picker_watcher_state.dart';

/// Everyone, with when you last spoke, for picking who an interaction was
/// with: the usual people as one-tap chips, everyone else by search.
@injectable
class PeoplePickerWatcherCubit extends Cubit<PeoplePickerWatcherState> {
  PeoplePickerWatcherCubit(this._people, this._interactions)
    : super(const PeoplePickerWatcherState());

  final IPersonRepository _people;
  final IInteractionRepository _interactions;
  StreamSubscription<Result<List<Person>>>? _peopleSubscription;
  StreamSubscription<Result<Map<String, LocalMoment>>>? _contactsSubscription;

  void start() {
    if (_peopleSubscription != null) return;
    _peopleSubscription = _people.watchAll(includeArchived: true).listen((
      result,
    ) {
      if (isClosed) return;
      result.match(
        _fail,
        (people) => emit(
          state.copyWith(people: people, status: PeoplePickerStatus.success),
        ),
      );
    });
    _contactsSubscription = _interactions.watchLastContacts().listen((result) {
      if (isClosed) return;
      result.match(
        _fail,
        (contacts) => emit(state.copyWith(lastContacts: contacts)),
      );
    });
  }

  void _fail(Failure failure) {
    log('PeoplePickerWatcherCubit: ${failure.message}');
    emit(state.copyWith(status: PeoplePickerStatus.failure));
  }

  @override
  Future<void> close() async {
    await _peopleSubscription?.cancel();
    await _contactsSubscription?.cancel();
    return super.close();
  }
}
