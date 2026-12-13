import 'package:flutter_test/flutter_test.dart';
import 'package:orbit/application/tags/tags_watcher/tags_watcher_cubit.dart';
import 'package:orbit_core/orbit_core.dart';
import 'package:orbit_core/testing.dart';

void main() {
  test('groups person tags by kind and leaves mood tags out', () async {
    final tags = FakeTagRepository(
      tags: const [
        Tag(id: 'f', kind: TagKind.role, label: 'friend'),
        Tag(id: 'k', kind: TagKind.trait, label: 'kind'),
        Tag(id: 'm', kind: TagKind.mood, label: 'calm'),
      ],
    );
    final cubit = TagsWatcherCubit(tags)..start(PersonInput.allowedTagKinds);
    addTearDown(cubit.close);
    await Future<void>.delayed(Duration.zero);

    final byKind = cubit.state.maybeWhen(
      success: (tags) => tags,
      orElse: () => const <TagKind, List<Tag>>{},
    );
    expect(byKind.keys.toSet(), PersonInput.allowedTagKinds);
    expect(byKind[TagKind.role]!.single.label, 'friend');
    expect(byKind[TagKind.habit], isEmpty);
    expect(
      byKind.values.expand((t) => t).any((t) => t.label == 'calm'),
      isFalse,
    );

    await tags.findOrCreate(TagKind.habit, 'early riser');
    await Future<void>.delayed(Duration.zero);
    expect(
      cubit.state.maybeWhen(
        success: (tags) => tags[TagKind.habit]!.single.label,
        orElse: () => '',
      ),
      'early riser',
    );
  });
}
