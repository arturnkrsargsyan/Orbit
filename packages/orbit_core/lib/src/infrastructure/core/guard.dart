import 'package:fpdart/fpdart.dart';
import 'package:orbit_core/src/domain/core/failure.dart';
import 'package:orbit_core/src/domain/core/result.dart';

/// Runs [body] and turns any thrown error into an [UnexpectedFailure].
/// Repositories wrap every database call in this.
FutureResult<T> guard<T>(String what, Future<T> Function() body) async {
  try {
    return Right(await body());
  } on Object catch (error, stackTrace) {
    return Left(
      UnexpectedFailure(
        'Could not $what: $error',
        cause: error,
        stackTrace: stackTrace,
      ),
    );
  }
}
