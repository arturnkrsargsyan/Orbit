import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/core/ui/layout/readable_width.dart';
import 'package:orbit/presentation/people/utils/person_labels.dart';
import 'package:orbit/presentation/people/widgets/appearance_section.dart';
import 'package:orbit/presentation/people/widgets/connections_section.dart';
import 'package:orbit/presentation/people/widgets/how_its_going.dart';
import 'package:orbit/presentation/people/widgets/person_header.dart';
import 'package:orbit/presentation/people/widgets/person_section.dart';
import 'package:orbit/presentation/people/widgets/recent_interactions.dart';
import 'package:orbit/presentation/plans/widgets/person_plans_section.dart';
import 'package:orbit_core/orbit_core.dart';

/// Everything on a person's page under the app bar, in the agreed order
/// (Stage 06 answers): the header, how it's going, recent interactions,
/// plans (Stage 07), connections, then what you know about them. How
/// things go changes often; facts rarely do. Fact sections without
/// anything to show are left out.
class PersonDetails extends StatelessWidget {
  const PersonDetails({
    required this.person,
    required this.today,
    required this.onEdit,
    required this.onRestore,
    required this.onOpenInteraction,
    required this.onSeeAll,
    this.nameKey,
    super.key,
  });

  final Person person;
  final LocalDate today;
  final VoidCallback onEdit;
  final VoidCallback onRestore;
  final ValueChanged<Interaction> onOpenInteraction;
  final VoidCallback onSeeAll;

  /// Passed to the header's name; see [PersonHeader.nameKey].
  final GlobalKey? nameKey;

  @override
  Widget build(BuildContext context) {
    final groups = person.tagsOf(TagKind.group);
    final roles = person.tagsOf(TagKind.role);
    final feelings = person.tagsOf(TagKind.feeling);
    final traits = person.tagsOf(TagKind.trait);
    final interests = person.tagsOf(TagKind.habit);
    final appearance = person.tagsOf(TagKind.appearance);
    final notes = person.notes;
    final howWeMet = person.howWeMet;
    final birthdayIn = PersonLabels.daysToBirthday(person.birthday, today);

    final sections = [
      if (groups.isNotEmpty || roles.isNotEmpty || feelings.isNotEmpty)
        PersonSection(
          title: 'Who they are to you',
          children: [
            if (groups.isNotEmpty)
              PersonFact(
                label: 'Groups',
                child: TagList(tags: groups),
              ),
            if (roles.isNotEmpty)
              PersonFact(
                label: 'Roles',
                child: TagList(tags: roles),
              ),
            if (feelings.isNotEmpty)
              PersonFact(
                label: 'How you feel',
                child: TagList(tags: feelings),
              ),
          ],
        ),
      if (traits.isNotEmpty || interests.isNotEmpty || notes != null)
        PersonSection(
          title: 'Character',
          children: [
            if (traits.isNotEmpty)
              PersonFact(
                label: 'Traits',
                child: TagList(tags: traits),
              ),
            if (interests.isNotEmpty)
              PersonFact(
                label: 'Interests',
                child: TagList(tags: interests),
              ),
            if (notes != null) PersonFact.text(label: 'Notes', text: notes),
          ],
        ),
      if (appearance.isNotEmpty) AppearanceSection(tags: appearance),
      if (!person.birthday.isEmpty ||
          !person.metDate.isEmpty ||
          howWeMet != null)
        PersonSection(
          title: 'Your history',
          children: [
            if (!person.birthday.isEmpty)
              PersonFact.text(
                label: birthdayIn == null
                    ? 'Birthday'
                    : PersonLabels.birthdaySoon(birthdayIn),
                text: PersonLabels.birthday(person.birthday, today),
              ),
            if (!person.metDate.isEmpty)
              PersonFact.text(
                label: 'Met',
                text: PersonLabels.metDate(person.metDate, today),
              ),
            if (howWeMet != null)
              PersonFact.text(label: 'How you met', text: howWeMet),
          ],
        ),
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        OrbitSpacing.screen,
        OrbitSpacing.sm,
        OrbitSpacing.screen,
        OrbitSpacing.fabClearance,
      ).readable(context),
      children: [
        if (person.isArchived) ...[
          _ArchivedBanner(onRestore: onRestore),
          const SizedBox(height: OrbitSpacing.lg),
        ],
        PersonHeader(person: person, nameKey: nameKey),
        const SizedBox(height: OrbitSpacing.xl),
        HowItsGoing(person: person),
        RecentInteractions(
          person: person,
          today: today,
          onOpen: onOpenInteraction,
          onSeeAll: onSeeAll,
        ),
        const SizedBox(height: OrbitSpacing.md),
        PersonPlansSection(person: person, today: today),
        const SizedBox(height: OrbitSpacing.md),
        ConnectionsSection(person: person),
        const SizedBox(height: OrbitSpacing.md),
        if (sections.isEmpty)
          _NothingYet(name: person.name, onEdit: onEdit)
        else
          for (final section in sections) ...[
            section,
            const SizedBox(height: OrbitSpacing.md),
          ],
      ],
    );
  }
}

class _ArchivedBanner extends StatelessWidget {
  const _ArchivedBanner({required this.onRestore});

  final VoidCallback onRestore;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.fromLTRB(
        OrbitSpacing.lg,
        OrbitSpacing.xs,
        OrbitSpacing.xs,
        OrbitSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: colors.surfaceMuted,
        borderRadius: OrbitRadii.mdAll,
      ),
      child: Row(
        children: [
          Icon(
            Icons.inventory_2_outlined,
            size: 18,
            color: colors.textSecondary,
          ),
          const SizedBox(width: OrbitSpacing.sm),
          Expanded(
            child: Text(
              'Archived. Their history stays.',
              style: context.text.bodyMedium,
            ),
          ),
          TextButton(onPressed: onRestore, child: const Text('Restore')),
        ],
      ),
    );
  }
}

class _NothingYet extends StatelessWidget {
  const _NothingYet({required this.name, required this.onEdit});

  final String name;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(OrbitSpacing.xl),
        child: Column(
          children: [
            Text(
              'Nothing more about $name yet',
              textAlign: TextAlign.center,
              style: context.text.titleMedium,
            ),
            const SizedBox(height: OrbitSpacing.xs),
            Text(
              'Add who they are to you, their character and your history.',
              textAlign: TextAlign.center,
              style: context.text.bodyMedium?.copyWith(
                color: context.colors.textSecondary,
              ),
            ),
            const SizedBox(height: OrbitSpacing.md),
            OutlinedButton.icon(
              onPressed: onEdit,
              icon: const Icon(Icons.edit_outlined, size: 18),
              label: const Text('Add details'),
            ),
          ],
        ),
      ),
    );
  }
}
