import 'package:flutter_test/flutter_test.dart';
import 'package:orbit/application/moods/mood_tags_watcher/mood_tags_watcher_cubit.dart';
import 'package:orbit_core/orbit_core.dart';
import 'package:orbit_core/testing.dart';

void main() {
  test('lists mood tags only, and follows new ones', () async {
    final tags = FakeTagRepository(
      tags: const [
        Tag(id: 'r', kind: TagKind.role, label: 'friend'),
        Tag(id: 'm', kind: TagKind.mood, label: 'calm'),
      ],
    );
    final cubit = MoodTagsWatcherCubit(tags)..start();
    addTearDown(cubit.close);

    List<String> labels() => cubit.state.maybeWhen(
      success: (tags) => [for (final t in tags) t.label],
      orElse: () => const [],
    );

    await Future<void>.delayed(Duration.zero);
    expect(labels(), ['calm']);

    await tags.findOrCreate(TagKind.mood, 'anxious');
    await Future<void>.delayed(Duration.zero);
    expect(labels(), ['anxious', 'calm']);
  });
}
