import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/ui/widgets/person_avatar.dart';
import 'package:orbit_core/orbit_core.dart';

/// A few small avatars overlapping, for "who was there" in a row.
class PersonAvatarStack extends StatelessWidget {
  const PersonAvatarStack({
    required this.people,
    this.size = defaultSize,
    super.key,
  });

  /// Fits beside a row title.
  static const double defaultSize = 22;

  /// Past this many the row's title names everyone anyway; more faces would
  /// only push the title aside.
  static const int maxShown = 3;

  /// Each avatar covers this share of the one before it.
  static const double _overlapShare = 0.3;

  final List<Person> people;
  final double size;

  @override
  Widget build(BuildContext context) {
    final shown = people.take(maxShown).toList();
    if (shown.isEmpty) return const SizedBox.shrink();
    final step = size * (1 - _overlapShare);
    return SizedBox(
      width: size + step * (shown.length - 1),
      height: size,
      child: Stack(
        children: [
          for (var i = 0; i < shown.length; i++)
            Positioned(
              left: step * i,
              child: DecoratedBox(
                // A thin outline in the surface colour keeps overlapping
                // faces apart.
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: context.colors.surface),
                ),
                child: PersonAvatar(
                  name: shown[i].name,
                  personId: shown[i].id,
                  size: size,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
