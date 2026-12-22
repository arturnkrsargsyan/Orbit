import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/core/ui/widgets/person_avatar.dart';
import 'package:orbit/presentation/core/ui/widgets/score_dot.dart';
import 'package:orbit/presentation/core/utils/date_labels.dart';
import 'package:orbit/presentation/people/utils/person_labels.dart';
import 'package:orbit_core/orbit_core.dart';

/// One person in the People list: avatar with the closeness ring, name,
/// when you last spoke, a cake when their birthday is near, and a dot in
/// the mood colours for how things went lately.
class PersonRow extends StatelessWidget {
  const PersonRow({
    required this.person,
    required this.lastContact,
    required this.today,
    this.lately,
    required this.onTap,
    this.isSelected = false,
    super.key,
  });

  /// Open beside the list (wide screens, D039).
  final bool isSelected;

  final Person person;
  final LocalMoment? lastContact;
  final LocalDate today;
  final VoidCallback onTap;

  /// The average of the latest ratings, or null with too few (Stage 04
  /// answers).
  final Score? lately;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final birthdayIn = PersonLabels.daysToBirthday(person.birthday, today);
    final subtitle = person.isArchived
        ? 'Archived'
        : DateLabels.lastContact(lastContact, today);

    return Semantics(
      button: true,
      label: [
        person.name,
        'closeness ${person.closeness.value} of ${Score.max}',
        subtitle,
        if (birthdayIn != null) PersonLabels.birthdaySoon(birthdayIn),
        if (lately case final score?) 'lately ${score.value} of ${Score.max}',
      ].join(', '),
      excludeSemantics: true,
      selected: isSelected,
      child: Material(
        color: isSelected ? colors.accentSoft : Colors.transparent,
        borderRadius: OrbitRadii.mdAll,
        child: InkWell(
          onTap: onTap,
          borderRadius: OrbitRadii.mdAll,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: OrbitSpacing.sm,
              vertical: OrbitSpacing.sm,
            ),
            child: Row(
              children: [
                Opacity(
                  // Archived people stay readable but step back.
                  opacity: person.isArchived ? 0.5 : 1,
                  child: PersonAvatar(
                    name: person.name,
                    personId: person.id,
                    closeness: person.closeness,
                  ),
                ),
                const SizedBox(width: OrbitSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              person.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.text.titleMedium,
                            ),
                          ),
                          if (birthdayIn != null) ...[
                            const SizedBox(width: OrbitSpacing.xs),
                            Tooltip(
                              message: PersonLabels.birthdaySoon(birthdayIn),
                              child: Icon(
                                Icons.cake_outlined,
                                size: 16,
                                color: colors.accent,
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: OrbitSpacing.xxs),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.text.bodySmall?.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (lately case final score?) ...[
                  const SizedBox(width: OrbitSpacing.sm),
                  Tooltip(
                    message: 'Lately: ${score.value} of ${Score.max}',
                    child: ScoreDot(score: score),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
