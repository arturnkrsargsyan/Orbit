import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/router/app_router.gr.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/core/ui/widgets/person_avatar.dart';
import 'package:orbit_core/orbit_core.dart';

/// A person's avatar and name in an insight; tapping opens their page.
class PersonLink extends StatelessWidget {
  const PersonLink({
    required this.person,
    this.subtitle,
    this.trailing,
    this.onOpen,
    super.key,
  });

  final Person person;

  /// Under the name; wraps rather than being cut.
  final String? subtitle;

  /// Next to the name, e.g. "+1.2".
  final Widget? trailing;

  /// Before their page opens: a sheet closing itself.
  final VoidCallback? onOpen;

  /// Smaller than in lists: here the person is part of a sentence.
  static const double _avatarSize = 32;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: OrbitRadii.mdAll,
      onTap: () {
        // The router outlives a sheet that [onOpen] closes.
        final router = context.router;
        onOpen?.call();
        router.push(PersonRoute(personId: person.id));
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: OrbitSpacing.xxs),
        child: Row(
          children: [
            PersonAvatar(
              name: person.name,
              personId: person.id,
              closeness: person.closeness,
              size: _avatarSize,
            ),
            const SizedBox(width: OrbitSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    person.name,
                    // The accent marks a name as a way to their page.
                    style: context.text.titleSmall?.copyWith(
                      color: context.colors.accent,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (subtitle case final subtitle?)
                    Text(
                      subtitle,
                      style: context.text.bodySmall?.copyWith(
                        color: context.colors.textSecondary,
                      ),
                    ),
                ],
              ),
            ),
            ?trailing,
          ],
        ),
      ),
    );
  }
}
