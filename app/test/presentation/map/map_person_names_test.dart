import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/map/widgets/map_person_names.dart';
import 'package:orbit_core/orbit_core.dart';

void main() {
  PersonNameCandidate name(
    String id,
    int closeness,
    double left, {
    bool isPicked = false,
  }) => PersonNameCandidate(
    id: id,
    closeness: closeness,
    rect: Rect.fromLTWH(left, 100, 40, 16),
    isPicked: isPicked,
  );

  test('names with room all show', () {
    expect(MapPersonNames.place([name('a', 5, 0), name('b', 5, 60)]), {
      'a',
      'b',
    });
  });

  test('where two overlap the closer person stays', () {
    expect(MapPersonNames.place([name('far', 3, 0), name('near', 8, 20)]), {
      'near',
    });
  });

  test('a name left out frees its spot for the next', () {
    // b loses to a, so c, who only touched b, shows.
    expect(
      MapPersonNames.place([
        name('a', 9, 0),
        name('b', 8, 30),
        name('c', 7, 60),
      ]),
      {'a', 'c'},
    );
  });

  test('whoever’s card is open is always named', () {
    expect(
      MapPersonNames.place([
        name('near', 10, 0),
        name('picked', 1, 20, isPicked: true),
      ]),
      {'picked'},
    );
  });

  group('who needs a name', () {
    const far = MapPersonNames.besideFacesFrom - 0.01;
    bool needed(
      double zoom, {
      bool hasPhoto = true,
      bool isSingledOut = false,
    }) => MapPersonNames.isNeeded(
      zoom: zoom,
      hasPhoto: hasPhoto,
      isSingledOut: isSingledOut,
    );

    test('a face only close up; without a photo always', () {
      expect(needed(MapPersonNames.besideFacesFrom), isTrue);
      expect(needed(far), isFalse);
      expect(needed(far, hasPhoto: false), isTrue);
    });

    test('someone you asked for, at any zoom', () {
      expect(needed(far, isSingledOut: true), isTrue);
    });
  });

  group('what the map calls them', () {
    Map<String, String> short(List<String> names) => MapPersonNames.shortNames([
      for (final (i, name) in names.indexed)
        Person(
          id: '$i',
          name: name,
          closeness: Score(5),
          createdAt: DateTime.utc(2026),
        ),
    ]);

    test('the first name', () {
      expect(short(['Maya Hart', 'Ben']).values, ['Maya', 'Ben']);
    });

    test('a last initial for two of the same name, any case', () {
      expect(short(['Ani Karapet', 'ani Petrosyan']).values, [
        'Ani K.',
        'ani P.',
      ]);
      expect(short(['Ani', 'Ani Petrosyan']).values, ['Ani', 'Ani P.']);
    });

    test('the full name when the initial is shared too', () {
      expect(short(['Ani Karapet', 'Ani Kocharyan', 'Ani Petrosyan']).values, [
        'Ani Karapet',
        'Ani Kocharyan',
        'Ani P.',
      ]);
    });
  });
}
