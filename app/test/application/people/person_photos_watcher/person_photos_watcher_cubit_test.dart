import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:orbit/application/people/person_photos_watcher/person_photos_watcher_cubit.dart';
import 'package:orbit_core/orbit_core.dart';
import 'package:orbit_core/testing.dart';

void main() {
  final jpeg = Uint8List.fromList([1, 2, 3]);

  test('follows who has a photo, and loads it', () async {
    final people = FakePersonRepository();
    final cubit = PersonPhotosWatcherCubit(people)..start();
    addTearDown(cubit.close);
    await pumpEventQueue();
    expect(cubit.state, isEmpty);

    PersonInput anna(PhotoEdit photo) =>
        PersonInput(name: 'Anna', closeness: Score(5), photo: photo);
    final id = (await people.create(anna(PhotoSet(jpeg))))
        .getOrElse((f) => throw StateError(f.message))
        .id;
    await pumpEventQueue();
    final version = cubit.state[id];
    expect(version, isNotNull);
    expect(await cubit.load(id), jpeg);

    await people.update(id, anna(PhotoSet(Uint8List.fromList([4]))));
    await pumpEventQueue();
    expect(cubit.state[id], isNot(version));

    await people.update(id, anna(const PhotoRemoved()));
    await pumpEventQueue();
    expect(cubit.state, isEmpty);
    expect(await cubit.load(id), isNull);
  });
}
