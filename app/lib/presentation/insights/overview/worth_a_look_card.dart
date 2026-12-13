import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/insights/utils/insight_texts.dart';
import 'package:orbit/presentation/insights/utils/worth_a_look.dart';
import 'package:orbit/presentation/insights/widgets/insight_card.dart';
import 'package:orbit/presentation/insights/widgets/person_link.dart';
import 'package:orbit/presentation/plans/widgets/plan_sheet.dart';
import 'package:orbit_core/orbit_core.dart';

/// What you might act on: people drifting, closer wishes going the wrong
/// way, a mistake noted again. Drifting and wishes get *Plan something*
/// (Stage 09 answers).
class WorthALookCard extends StatelessWidget {
  const WorthALookCard({required this.items, required this.people, super.key});

  final List<WorthALook> items;
  final Map<String, Person> people;

  @override
  Widget build(BuildContext context) {
    return InsightCard(
      title: 'Worth a look',
      children: [
        for (final (i, item) in items.indexed) ...[
          if (i > 0) const Divider(height: 1),
          switch (item) {
            Drifting(:final personId, :final rhythm) => _PersonItem(
              person: people[personId],
              text:
                  'You usually meet every ~'
                  '${InsightTexts.span(rhythm.usualGapDays)}. It’s been '
                  '${InsightTexts.span(rhythm.daysSinceLast)}.',
            ),
            WishFading(:final wish) => _PersonItem(
              person: wish.person,
              text: _wishText(wish.frequency),
            ),
            MistakeAgain(:final stat) => _MistakeItem(stat: stat),
          },
        ],
      ],
    );
  }

  static String _wishText(PersonFrequency frequency) {
    final usual = frequency.usualPerPeriod!.round();
    return 'You’d like to be closer, but you’ve met less than usual: '
        '${InsightTexts.count(frequency.recent, 'time')} in the last '
        '${frequency.period} days, usually about $usual.';
  }
}

class _PersonItem extends StatelessWidget {
  const _PersonItem({required this.person, required this.text});

  /// Null only if the person went missing between snapshot and build.
  final Person? person;
  final String text;

  @override
  Widget build(BuildContext context) {
    final person = this.person;
    if (person == null) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PersonLink(person: person),
        const SizedBox(height: OrbitSpacing.xs),
        Text(text, style: context.text.bodyMedium),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            onPressed: () => showPlanSheet(context, personId: person.id),
            icon: const Icon(Icons.event_outlined),
            label: const Text('Plan something'),
          ),
        ),
      ],
    );
  }
}

class _MistakeItem extends StatelessWidget {
  const _MistakeItem({required this.stat});

  final MistakeStat stat;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: OrbitSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.replay, color: context.colors.textSecondary),
          const SizedBox(width: OrbitSpacing.sm),
          Expanded(
            child: Text(
              '“${stat.tag.label}” came up again this week: '
              '${InsightTexts.count(stat.recentCount, 'time')} in the last '
              '${InsightThresholds.mistakeRecurringDays} days.',
              style: context.text.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}
