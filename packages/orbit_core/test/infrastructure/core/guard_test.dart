import 'package:orbit_core/src/domain/core/failure.dart';
import 'package:orbit_core/src/infrastructure/core/guard.dart';
import 'package:test/test.dart';

void main() {
  test('returns Right with the value', () async {
    final result = await guard('count', () async => 3);
    expect(result.getRight().toNullable(), 3);
  });

  test('turns a thrown error into an UnexpectedFailure', () async {
    final result = await guard<int>('count', () => throw StateError('boom'));
    final failure = result.getLeft().toNullable();
    expect(failure, isA<UnexpectedFailure>());
    expect(failure!.message, contains('Could not count'));
    expect((failure as UnexpectedFailure).cause, isA<StateError>());
  });
}
