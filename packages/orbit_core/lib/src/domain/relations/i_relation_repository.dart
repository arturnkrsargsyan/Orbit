import 'package:fpdart/fpdart.dart';
import 'package:orbit_core/src/domain/core/result.dart';
import 'package:orbit_core/src/domain/relations/relation.dart';

abstract interface class IRelationRepository {
  /// Relations where [personId] is on either side.
  Stream<Result<List<Relation>>> watchForPerson(String personId);

  /// Every relation, for the connection graph.
  Stream<Result<List<Relation>>> watchAll();

  FutureResult<Relation> create(RelationInput input);

  FutureResult<Relation> update(String id, RelationInput input);

  FutureResult<Unit> delete(String id);
}
