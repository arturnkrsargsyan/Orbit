import 'dart:async';
import 'dart:developer';
import 'dart:typed_data';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:orbit_core/orbit_core.dart';

/// Who has a photo, for the whole app (vault: D059): person ID to a version
/// that changes with the picture. The pictures load one by one, when an
/// avatar shows.
@injectable
class PersonPhotosWatcherCubit extends Cubit<Map<String, String>> {
  PersonPhotosWatcherCubit(this._people) : super(const {});

  final IPersonRepository _people;
  StreamSubscription<Result<Map<String, String>>>? _subscription;

  void start() {
    _subscription ??= _people.watchPhotoVersions().listen((result) {
      if (isClosed) return;
      // Without photos everyone still has initials: nothing to report.
      result.match(
        (failure) => log('PersonPhotosWatcherCubit: ${failure.message}'),
        emit,
      );
    });
  }

  /// The picture of [personId], or null when it can't be read.
  Future<Uint8List?> load(String personId) async =>
      (await _people.loadPhoto(personId)).match((failure) {
        log('PersonPhotosWatcherCubit.load: ${failure.message}');
        return null;
      }, (jpeg) => jpeg);

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
