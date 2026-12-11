import 'package:fpdart/fpdart.dart';
import 'package:orbit_core/src/domain/core/failure.dart';

/// The outcome of an operation: a [Failure] on the left, a value on the right.
typedef Result<T> = Either<Failure, T>;

/// An operation that completes later with a [Result].
typedef FutureResult<T> = Future<Result<T>>;
