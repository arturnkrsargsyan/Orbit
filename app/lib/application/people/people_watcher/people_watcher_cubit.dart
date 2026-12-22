import 'dart:async';
import 'dart:developer';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:orbit_core/orbit_core.dart';

part 'people_watcher_cubit.freezed.dart';
part 'people_watcher_state.dart';

/// Everyone, with their last contact, plus the search, filter and sort the
/// user picked: one search and one filter for the list and the map (vault:
/// D054). The sort is saved between launches;
/// search and filters start empty each time (Stage 04 answers).
@injectable
class PeopleWatcherCubit extends Cubit<PeopleWatcherState> {
  PeopleWatcherCubit(
    this._people,
    this._interactions,
    this._settings,
    this._clock,
  ) : super(PeopleWatcherState(today: LocalMoment.now(_clock).date));

  final IPersonRepository _people;
  final IInteractionRepository _interactions;
  final ISettingsRepository _settings;
  final Clock _clock;
  StreamSubscription<Result<List<Person>>>? _peopleSubscription;
  StreamSubscription<Result<Map<String, LocalMoment>>>? _contactsSubscription;
  StreamSubscription<Result<Map<String, List<Score>>>>? _ratingsSubscription;

  Future<void> start() async {
    if (_peopleSubscription != null) return;
    final sort = (await _settings.getPeopleSort()).getOrElse(
      (_) => PeopleSort.name,
    );
    if (isClosed) return;
    emit(state.copyWith(sort: sort));
    _subscribe();
  }

  void retry() {
    _unsubscribe();
    emit(state.copyWith(status: PeopleStatus.inProgress));
    _subscribe();
  }

  void setQuery(String query) => emit(state.copyWith(query: query));

  void setSort(PeopleSort sort) {
    emit(state.copyWith(sort: sort));
    unawaited(
      _settings.setPeopleSort(sort).then((result) {
        result.match(
          (failure) => log('PeopleWatcherCubit.setSort: ${failure.message}'),
          (_) {},
        );
      }),
    );
  }

  void setFilter(PeopleFilter filter) => emit(state.copyWith(filter: filter));

  void removeTag(Tag tag) => setFilter(
    state.filter.copyWith(tags: {...state.filter.tags}..remove(tag)),
  );

  void clearFilters() => setFilter(const PeopleFilter());

  void _subscribe() {
    _peopleSubscription = _people.watchAll(includeArchived: true).listen((
      result,
    ) {
      if (isClosed) return;
      result.match(_fail, (people) {
        emit(
          state.copyWith(
            people: people,
            status: PeopleStatus.success,
            today: LocalMoment.now(_clock).date,
          ),
        );
      });
    });
    _contactsSubscription = _interactions.watchLastContacts().listen((result) {
      if (isClosed) return;
      result.match(_fail, (contacts) {
        emit(
          state.copyWith(
            lastContacts: contacts,
            today: LocalMoment.now(_clock).date,
          ),
        );
      });
    });
    _subscribeRatings();
  }

  void _subscribeRatings() {
    _ratingsSubscription = _interactions
        .watchRecentRatings(perPerson: PeopleWatcherState.latelyRatings)
        .listen((result) {
          if (isClosed) return;
          // The dot is extra: without it the list still works, so a failure
          // here is only logged.
          result.match(
            (failure) => log('PeopleWatcherCubit ratings: ${failure.message}'),
            (ratings) => emit(state.copyWith(recentRatings: ratings)),
          );
        });
  }

  void _fail(Failure failure) {
    log('PeopleWatcherCubit: ${failure.message}');
    emit(state.copyWith(status: PeopleStatus.failure));
  }

  void _unsubscribe() {
    unawaited(_peopleSubscription?.cancel());
    unawaited(_contactsSubscription?.cancel());
    unawaited(_ratingsSubscription?.cancel());
    _peopleSubscription = null;
    _contactsSubscription = null;
    _ratingsSubscription = null;
  }

  @override
  Future<void> close() async {
    await _peopleSubscription?.cancel();
    await _contactsSubscription?.cancel();
    await _ratingsSubscription?.cancel();
    return super.close();
  }
}
