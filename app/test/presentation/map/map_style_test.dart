import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/map/widgets/map_style.dart';
import 'package:orbit_core/orbit_core.dart';

void main() {
  MapPerson dot(Lift? lift, MapRecency recency) => MapPerson(
    person: Person(
      id: 'ani',
      name: 'Ani',
      closeness: Score(5),
      createdAt: DateTime.utc(2026),
    ),
    recentCount: 0,
    size: 0,
    lift: lift,
    lastSeen: null,
    recency: recency,
  );

  for (final (name, theme) in [
    ('dark', OrbitTheme.dark()),
    ('light', OrbitTheme.light()),
  ]) {
    testWidgets('$name: a faded circle keeps its initials and name readable', (
      tester,
    ) async {
      late MapStyle style;
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Builder(
            builder: (context) {
              style = MapStyle.of(context);
              return const SizedBox();
            },
          ),
        ),
      );
      for (final lift in [...Lift.values, null]) {
        for (final recency in MapRecency.values) {
          final person = dot(lift, recency);
          final circle = style.dotOf(person);
          expect(circle.a, 1, reason: 'no line shows through');
          expect(
            ColorContrast.ratio(style.initialsOn(person), circle),
            greaterThanOrEqualTo(ColorContrast.minimumForText),
            reason: '$lift, $recency',
          );
        }
      }
      expect(
        ColorContrast.ratio(style.name.color!, style.background),
        greaterThanOrEqualTo(ColorContrast.minimumForText),
      );
    });
  }
}
