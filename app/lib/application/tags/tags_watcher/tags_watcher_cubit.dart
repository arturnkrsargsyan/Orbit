import 'dart:async';
import 'dart:developer';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:orbit_core/orbit_core.dart';

part 'tags_watcher_cubit.freezed.dart';
part 'tags_watcher_state.dart';

/// The tags of a few kinds, grouped by kind: person kinds for the person
/// form and the People filter, interaction and mistake tags for the
/// interaction form.
@injectable
class TagsWatcherCubit extends Cubit<TagsWatcherState> {
  TagsWatcherCubit(this._tags) : super(const TagsWatcherState.initial());

  final ITagRepository _tags;
  final _subscriptions = <StreamSubscription<Result<List<Tag>>>>[];
  final _byKind = <TagKind, List<Tag>>{};

  void start(Set<TagKind> kinds) {
    if (_subscriptions.isNotEmpty) return;
    emit(const TagsWatcherState.inProgress());
    for (final kind in kinds) {
      _subscriptions.add(
        _tags.watchByKind(kind).listen((result) {
          if (isClosed) return;
          result.match(
            (failure) {
              log('TagsWatcherCubit: ${failure.message}');
              emit(const TagsWatcherState.failure());
            },
            (tags) {
              _byKind[kind] = tags;
              // Shown once every kind has answered, so chips don't pop in
              // one section at a time.
              if (_byKind.length == kinds.length) {
                emit(TagsWatcherState.success(tags: {..._byKind}));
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
