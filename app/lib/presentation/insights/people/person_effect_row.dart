import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/insights/utils/insight_texts.dart';
import 'package:orbit/presentation/insights/widgets/early_sign_badge.dart';
import 'package:orbit/presentation/insights/widgets/person_link.dart';
import 'package:orbit_core/orbit_core.dart';

/// One person's mood change, with how many interactions it's based on and
/// how many were in a group. Opens to the split (just you two / in a
/// group) and the ratings (Stage 08 answers). The name opens their page.
///
/// Stateful only for being open.
class PersonEffectRow extends StatefulWidget {
  const PersonEffectRow({
    required this.effect,
    required this.person,
    super.key,
  });

  final PersonEffect effect;
  final Person person;

  @override
  State<PersonEffectRow> createState() => _PersonEffectRowState();
}

class _PersonEffectRowState extends State<PersonEffectRow> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final effect = widget.effect;
    final mood = effect.mood.value!;
    final secondary = context.text.bodySmall?.copyWith(
      color: context.colors.textSecondary,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: PersonLink(
                person: widget.person,
                trailing: Text(
                  InsightTexts.signed(mood.change),
                  style: context.text.titleSmall,
                ),
              ),
            ),
            IconButton(
              tooltip: _open ? 'Less' : 'More',
              icon: Icon(_open ? Icons.expand_less : Icons.expand_more),
              onPressed: () => setState(() => _open = !_open),
            ),
          ],
        ),
        Wrap(
          spacing: OrbitSpacing.sm,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              InsightTexts.basis(mood.count, group: mood.groupCount),
              style: secondary,
            ),
            if (effect.mood.strength == InsightStrength.earlySign)
              const EarlySignBadge(),
          ],
        ),
        if (_open) ...[
          const SizedBox(height: OrbitSpacing.sm),
          ..._details(context, effect, mood),
        ],
        const SizedBox(height: OrbitSpacing.sm),
      ],
    );
  }

  List<Widget> _details(
    BuildContext context,
    PersonEffect effect,
    MoodEffect mood,
  ) {
    final body = context.text.bodyMedium;
    final rating = effect.rating;
    return [
      Text(
        'Your mood: ${InsightTexts.number(mood.averageBefore)} before → '
        '${InsightTexts.number(mood.averageAfter)} after',
        style: body,
      ),
      if (effect.moodSplit case final split?)
        Text(
          InsightTexts.split(split, (e) => InsightTexts.signed(e.change)),
          style: body,
        )
      else if (mood.groupCount > 0)
        Text(
          'Just you two against in a group shows at '
          '${InsightThresholds.splitMin} of each',
          style: body,
        ),
      if (rating.value case final summary?) ...[
        Text(
          'Rated ${InsightTexts.number(summary.average)} on average · '
          '${InsightTexts.basis(summary.count, group: summary.groupCount).toLowerCase()}',
          style: body,
        ),
        if (effect.ratingSplit case final split?)
          Text(
            InsightTexts.split(split, (r) => InsightTexts.number(r.average)),
            style: body,
          ),
      ] else
        Text(
          'Ratings show once ${InsightThresholds.ratingMin} interactions '
          'are rated (${rating.count} so far)',
          style: body,
        ),
    ];
  }
}
