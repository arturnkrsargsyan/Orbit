import 'package:flutter_test/flutter_test.dart';
import 'package:orbit/presentation/map/widgets/map_labels.dart';
import 'package:orbit_core/orbit_core.dart';

void main() {
  String label(String? name, int count) => MapLabels.group(
    MapGroup(
      id: 'a',
      name: name,
      personIds: [for (var i = 0; i < count; i++) 'p$i'],
    ),
  );

  test('group names are plural, capitalised, with the count', () {
    expect(label('colleague', 9), 'Colleagues · 9');
    expect(label('boss', 2), 'Bosses · 2');
    expect(label('family', 4), 'Families · 4');
    expect(label('Best friend', 3), 'Best friends · 3');
    expect(label('day', 2), 'Days · 2');
  });

  test('a group without a name counts its people', () {
    expect(label(null, 5), '5 people');
  });
}
