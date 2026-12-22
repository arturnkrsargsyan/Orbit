import 'dart:async';
import 'dart:developer';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:orbit_core/orbit_core.dart';

part 'tag_list_holder_cubit.freezed.dart';
part 'tag_list_holder_state.dart';

/// One kind's tags in Settings → Tags (vault: D049): add, rename, remove
/// and put them in order. A move shows at once and is saved after, so a
/// dragged row doesn't jump back while the database catches up.
@injectable
class TagListHolderCubit extends Cubit<TagListHolderState> {
  TagListHolderCubit(this._tags) : super(const TagListHolderState());

  final ITagRepository _tags;
  StreamSubscription<Result<List<Tag>>>? _subscription;
  late TagKind _kind;

  void start(TagKind kind) {
    if (_subscription != null) return;
    _kind = kind;
    _subscription = _tags.watchByKind(kind).listen((result) {
      if (isClosed) return;
      result.match(
        (failure) {
          log('TagListHolderCubit: ${failure.message}');
          emit(state.copyWith(loadFailed: true));
        },
        (tags) =>
            emit(state.copyWith(tags: tags, isLoaded: true, loadFailed: false)),
      );
    });
  }

  /// Adds a tag with [label]. One that already exists (ignoring case) is
  /// pointed out instead of doubled.
  Future<void> add(String label) async {
    final key = TagLabel.matchKey(label);
    if (key.isEmpty) return;
    if (state.tags.any((tag) => TagLabel.matchKey(tag.label) == key)) {
      emit(state.copyWith(problem: TagListProblem.alreadyExists));
      return;
    }
    final result = await _tags.findOrCreate(_kind, label);
    _reportFailure(result, TagListProblem.couldNotSave);
  }

  Future<void> rename(Tag tag, String label) async {
    if (TagLabel.normalise(label) == tag.label) return;
    final result = await _tags.rename(tag.id, label);
    // The only check rename makes is for a label already in use.
    _reportFailure(result, TagListProblem.alreadyExists);
  }

  /// For connection labels: whether [tag] goes both ways (vault: D050).
  Future<void> setMutual(Tag tag, {required bool mutual}) async {
    final result = await _tags.setMutual(tag.id, mutual: mutual);
    _reportFailure(result, TagListProblem.couldNotSave);
  }

  Future<void> remove(Tag tag) async {
    final result = await _tags.delete(tag.id);
    // Delete refuses only a relation label that connections still use.
    _reportFailure(result, TagListProblem.usedByConnections);
  }

  /// Moves the tag at [from] so it ends up at [to].
  Future<void> move(int from, int to) async {
    final tags = [...state.tags];
    tags.insert(to, tags.removeAt(from));
    emit(state.copyWith(tags: tags));
    final result = await _tags.reorder(_kind, [for (final tag in tags) tag.id]);
    _reportFailure(result, TagListProblem.couldNotSave);
  }

  void problemShown() => emit(state.copyWith(problem: null));

  /// Shows [validation] for a refused change, [TagListProblem.couldNotSave]
  /// for anything else that failed.
  void _reportFailure<T>(Result<T> result, TagListProblem validation) {
    final failure = result.getLeft().toNullable();
    if (failure == null || isClosed) return;
    log('TagListHolderCubit: ${failure.message}');
    emit(
      state.copyWith(
        problem: failure is ValidationFailure
            ? validation
            : TagListProblem.couldNotSave,
      ),
    );
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
