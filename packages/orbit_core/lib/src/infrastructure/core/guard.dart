import 'package:fpdart/fpdart.dart';
import 'package:orbit_core/src/domain/core/failure.dart';
import 'package:orbit_core/src/domain/core/result.dart';

/// Thrown inside a repository (often inside a transaction, so it rolls back)
/// to return a specific [Failure] from [guard].
final class FailureException implements Exception {
  const FailureException(this.failure);

  final Failure failure;

  @override
  String toString() => 'FailureException($failure)';
}

/// Runs [body]. A [FailureException] becomes its failure; any other error
/// becomes an [UnexpectedFailure]. Repositories wrap every call in this.
FutureResult<T> guard<T>(String what, Future<T> Function() body) async {
  try {
    return Right(await body());
  } on FailureException catch (error) {
    return Left(error.failure);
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

/// Shorthand for failing with a [ValidationFailure].
Never invalid(String message) =>
    throw FailureException(ValidationFailure(message));

/// Shorthand for failing with a [NotFoundFailure].
Never notFound(String message) =>
    throw FailureException(NotFoundFailure(message));
