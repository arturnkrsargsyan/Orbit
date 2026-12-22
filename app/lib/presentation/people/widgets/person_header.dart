import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/core/ui/widgets/person_avatar.dart';
import 'package:orbit/presentation/people/utils/person_labels.dart';
import 'package:orbit_core/orbit_core.dart';

/// The top of a person's page: a large avatar, the name, closeness, and how
/// that compares with the closeness you'd like (D028).
class PersonHeader extends StatelessWidget {
  const PersonHeader({required this.person, this.nameKey, super.key});

  final Person person;

  /// On the name, so the page can tell when it has scrolled out of sight.
  final GlobalKey? nameKey;

  /// Large enough for the closeness ring to read at a glance.
  static const double _avatarSize = 96;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final gap = PersonLabels.closenessGap(
      person.closeness,
      person.desiredCloseness,
    );
    final desired = person.desiredCloseness?.value;
    final now = person.closeness.value;
    final gapIcon = desired == null || desired == now
        ? Icons.check_circle_outline
        : desired > now
        ? Icons.north_east
        : Icons.south_east;

    return Column(
      children: [
        PersonAvatar(
          name: person.name,
          personId: person.id,
          closeness: person.closeness,
          size: _avatarSize,
        ),
        const SizedBox(height: OrbitSpacing.md),
        Text(
          person.name,
          key: nameKey,
          textAlign: TextAlign.center,
          style: context.text.headlineSmall,
        ),
        const SizedBox(height: OrbitSpacing.xs),
        Text(
          'Closeness $now of ${Score.max}',
          style: context.text.bodyMedium?.copyWith(color: colors.textSecondary),
        ),
        if (gap != null) ...[
          const SizedBox(height: OrbitSpacing.xxs),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(gapIcon, size: 16, color: colors.accent),
              const SizedBox(width: OrbitSpacing.xxs),
              Flexible(
                child: Text(
                  gap,
                  style: context.text.bodySmall?.copyWith(color: colors.accent),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
