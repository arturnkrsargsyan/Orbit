import 'dart:async';
import 'dart:developer';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:orbit_core/orbit_core.dart';

part 'mood_tags_watcher_cubit.freezed.dart';
part 'mood_tags_watcher_state.dart';

/// Watches the mood tags, most used first, for the mood sheet's chips.
@injectable
class MoodTagsWatcherCubit extends Cubit<MoodTagsWatcherState> {
  MoodTagsWatcherCubit(this._tags)
    : super(const MoodTagsWatcherState.initial());

  final ITagRepository _tags;
  StreamSubscription<Result<List<Tag>>>? _subscription;

  void start() {
    if (_subscription != null) return;
    emit(const MoodTagsWatcherState.inProgress());
    _subscription = _tags.watchByKind(TagKind.mood).listen((result) {
      if (isClosed) return;
      result.match((failure) {
        log('MoodTagsWatcherCubit: ${failure.message}');
        emit(const MoodTagsWatcherState.failure());
      }, (tags) => emit(MoodTagsWatcherState.success(tags: tags)));
    });
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
