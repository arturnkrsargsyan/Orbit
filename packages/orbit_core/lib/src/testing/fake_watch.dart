import 'dart:async';

import 'package:fpdart/fpdart.dart';
import 'package:orbit_core/src/domain/core/failure.dart';
import 'package:orbit_core/src/domain/core/result.dart';

/// A stream for fakes: emits [read] now and again after every event on
/// [changes]. [failure] (when it returns one) is emitted instead of data; a
/// [StateError] from [read] becomes a [NotFoundFailure].
///
/// Built on a controller, not `async*`: cancelling must complete (see
/// `watchLoad`).
Stream<Result<T>> fakeWatch<T>(
  Stream<void> changes,
  T Function() read, {
  Failure? Function()? failure,
}) {
  Result<T> load() {
    final failed = failure?.call();
    if (failed != null) return Left(failed);
    try {
      return Right(read());
    } on StateError catch (error) {
      return Left(NotFoundFailure(error.message));
    }
  }

  late final StreamController<Result<T>> controller;
  StreamSubscription<void>? subscription;
  controller = StreamController<Result<T>>(
    onListen: () {
      subscription = changes.listen((_) => controller.add(load()));
      controller.add(load());
    },
    onCancel: () async {
      await subscription?.cancel();
      await controller.close();
    },
  );
  return controller.stream;
}
