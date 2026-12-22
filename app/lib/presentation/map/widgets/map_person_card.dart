import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/core/ui/widgets/person_avatar.dart';
import 'package:orbit/presentation/map/widgets/map_card_frame.dart';
import 'package:orbit/presentation/map/widgets/map_fact_pill.dart';
import 'package:orbit/presentation/map/widgets/map_labels.dart';
import 'package:orbit/presentation/map/widgets/map_style.dart';
import 'package:orbit_core/orbit_core.dart';

/// The card a tapped dot opens (vault: D037): who they are to you at a
/// glance, the way into their profile, and Connections.
///
/// Each fact wears the colour it has on the map: lift in the dot's
/// colour, connections in their group's, so the card and the map read as
/// one.
class MapPersonCard extends StatelessWidget {
  const MapPersonCard({
    required this.person,
    required this.group,
    required this.connections,
    required this.focused,
    required this.today,
    required this.style,
    required this.onOpenProfile,
    required this.onConnections,
    required this.onClose,
    super.key,
  });

  final MapPerson person;

  /// Their island on the map; null when they're on none.
  final MapGroup? group;
  final int connections;

  /// Whether Connections is on for this person.
  final bool focused;
  final LocalDate today;
  final MapStyle style;
  final VoidCallback onOpenProfile;
  final VoidCallback onConnections;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final group = this.group;
    final tone = group == null ? null : style.toneOf(group.id);
    final lift = person.lift;
    final alsoIn = MapLabels.alsoIn(person.person, group);
    return MapCardFrame(
      onClose: onClose,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              PersonAvatar(
                name: person.person.name,
                personId: person.person.id,
                closeness: person.person.closeness,
              ),
              const SizedBox(width: OrbitSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      person.person.name,
                      style: context.text.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (group != null && tone != null)
                      Text(
                        MapLabels.group(group),
                        style: context.text.labelLarge?.copyWith(
                          color: tone,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    // Someone sits on one island only: name the rest.
                    if (alsoIn != null)
                      Text(
                        alsoIn,
                        style: context.text.labelMedium?.copyWith(
                          color: colors.textSecondary,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: OrbitSpacing.md),
          Wrap(
            spacing: OrbitSpacing.sm,
            runSpacing: OrbitSpacing.sm,
            children: [
              MapFactPill(
                icon: Icons.favorite_rounded,
                label: MapLabels.closeness(person),
                color: colors.accent,
              ),
              MapFactPill(
                icon: Icons.schedule_rounded,
                label: MapLabels.lastSeen(person, today),
                // Lately in the accent; longer ago steps back, as the dot
                // fades.
                color: person.recency == MapRecency.recent
                    ? colors.accent
                    : colors.textSecondary,
              ),
              MapFactPill(
                icon: switch (lift) {
                  Lift.lifts => Icons.trending_up_rounded,
                  Lift.drains => Icons.trending_down_rounded,
                  Lift.steady => Icons.trending_flat_rounded,
                  null => Icons.hourglass_empty_rounded,
                },
                label: MapLabels.lift(lift),
                color: style.liftColor(lift),
              ),
              MapFactPill(
                icon: Icons.hub_rounded,
                label: MapLabels.connections(connections),
                color: tone ?? colors.textSecondary,
              ),
            ],
          ),
          const SizedBox(height: OrbitSpacing.md),
          Row(
            children: [
              Expanded(
                child: FilledButton.tonal(
                  onPressed: onOpenProfile,
                  child: const Text('Open profile'),
                ),
              ),
              const SizedBox(width: OrbitSpacing.sm),
              Expanded(
                child: OutlinedButton(
                  onPressed: connections == 0 ? null : onConnections,
                  // Off again shows everyone: the button says where it
                  // takes you.
                  child: Text(focused ? 'Everyone' : 'Connections'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
