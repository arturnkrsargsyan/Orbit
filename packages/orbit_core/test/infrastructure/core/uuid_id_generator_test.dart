import 'package:orbit_core/src/infrastructure/core/uuid_id_generator.dart';
import 'package:test/test.dart';

void main() {
  final ids = UuidIdGenerator();

  test('makes unique version 7 UUIDs', () {
    final made = List.generate(1000, (_) => ids.newId());
    expect(made.toSet(), hasLength(1000));
    expect(made.first, matches(RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-7')));
  });

  test('later IDs sort after earlier ones', () async {
    final first = ids.newId();
    await Future<void>.delayed(const Duration(milliseconds: 2));
    final second = ids.newId();
    expect(second.compareTo(first), greaterThan(0));
  });
}
