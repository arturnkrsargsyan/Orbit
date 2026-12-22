import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:orbit/application/tags/tag_list_holder/tag_list_holder_cubit.dart';
import 'package:orbit_core/orbit_core.dart';
import 'package:orbit_core/testing.dart';

/// Refuses every delete as a relation label in use would be.
class _InUseTags extends FakeTagRepository {
  _InUseTags({super.tags});

  @override
  FutureResult<Unit> delete(String id) async =>
      const Left(ValidationFailure('Used by 2 relations'));
}

void main() {
  const friend = Tag(id: 'f', kind: TagKind.role, label: 'friend');
  const boss = Tag(id: 'b', kind: TagKind.role, label: 'boss');
  const aunt = Tag(id: 'a', kind: TagKind.role, label: 'aunt');

  Future<TagListHolderCubit> started(FakeTagRepository tags) async {
    final cubit = TagListHolderCubit(tags)..start(TagKind.role);
    await pumpEventQueue();
    return cubit;
  }

  List<String> labels(TagListHolderCubit cubit) => [
    for (final tag in cubit.state.tags) tag.label,
  ];

  test('a move shows at once and is saved', () async {
    final tags = FakeTagRepository(tags: const [friend, boss, aunt]);
    final cubit = await started(tags);
    expect(labels(cubit), ['aunt', 'boss', 'friend']);

    final moving = cubit.move(2, 0);
    expect(labels(cubit), ['friend', 'aunt', 'boss']);
    await moving;
    await pumpEventQueue();
    expect(labels(cubit), ['friend', 'aunt', 'boss']);
    final saved = await tags.watchByKind(TagKind.role).first;
    expect(saved.getOrElse((_) => []).map((t) => t.label), [
      'friend',
      'aunt',
      'boss',
    ]);
    await cubit.close();
  });

  test('adding a label that exists says so instead of doubling', () async {
    final tags = FakeTagRepository(tags: const [friend]);
    final cubit = await started(tags);
    await cubit.add(' Friend ');
    expect(cubit.state.problem, TagListProblem.alreadyExists);
    expect(tags.tags, hasLength(1));

    cubit.problemShown();
    await cubit.add('mentor');
    await pumpEventQueue();
    expect(cubit.state.problem, isNull);
    expect(labels(cubit), ['friend', 'mentor']);
    await cubit.close();
  });

  test('a label connections use is pointed out, not removed', () async {
    final cubit = await started(_InUseTags(tags: const [friend]));
    await cubit.remove(friend);
    expect(cubit.state.problem, TagListProblem.usedByConnections);
    expect(labels(cubit), ['friend']);
    await cubit.close();
  });
}
