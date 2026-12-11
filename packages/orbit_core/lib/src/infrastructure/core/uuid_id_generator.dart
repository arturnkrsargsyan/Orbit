import 'package:injectable/injectable.dart';
import 'package:orbit_core/src/domain/core/id_generator.dart';
import 'package:uuid/uuid.dart';

/// UUID v7 IDs: a millisecond timestamp followed by random bits, so they are
/// unique across devices and sort by creation time.
@LazySingleton(as: IdGenerator)
class UuidIdGenerator implements IdGenerator {
  UuidIdGenerator();

  static const _uuid = Uuid();

  @override
  String newId() => _uuid.v7();
}
