import 'dart:async';
import 'dart:developer';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:orbit_core/orbit_core.dart';

part 'person_tags_watcher_cubit.freezed.dart';
part 'person_tags_watcher_state.dart';

/// Role, trait, habit and feeling tags, for the person form's chips and the
/// People filter.
@injectable
class PersonTagsWatcherCubit extends Cubit<PersonTagsWatcherState> {
  PersonTagsWatcherCubit(this._tags)
    : super(const PersonTagsWatcherState.initial());

  final ITagRepository _tags;
  final _subscriptions = <StreamSubscription<Result<List<Tag>>>>[];
  final _byKind = <TagKind, List<Tag>>{};

  void start() {
    if (_subscriptions.isNotEmpty) return;
    emit(const PersonTagsWatcherState.inProgress());
    for (final kind in PersonInput.allowedTagKinds) {
      _subscriptions.add(
        _tags.watchByKind(kind).listen((result) {
          if (isClosed) return;
          result.match(
            (failure) {
              log('PersonTagsWatcherCubit: ${failure.message}');
              emit(const PersonTagsWatcherState.failure());
            },
            (tags) {
              _byKind[kind] = tags;
              // Shown once every kind has answered, so chips don't pop in
              // one section at a time.
              if (_byKind.length == PersonInput.allowedTagKinds.length) {
                emit(PersonTagsWatcherState.success(tags: {..._byKind}));
              }
            },
          );
        }),
      );
    }
  }

  @override
  Future<void> close() async {
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    return super.close();
  }
}
