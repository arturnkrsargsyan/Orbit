import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/insights/utils/insight_colors.dart';
import 'package:orbit/presentation/insights/utils/insight_texts.dart';
import 'package:orbit/presentation/insights/visuals/diverging_bar.dart';
import 'package:orbit/presentation/insights/visuals/score_dumbbell.dart';
import 'package:orbit/presentation/insights/widgets/confidence_meter.dart';
import 'package:orbit/presentation/insights/widgets/person_link.dart';
import 'package:orbit_core/orbit_core.dart';

/// One person's mood change as a bar from zero, coloured by direction, with
/// what it's based on and how sure it is. Opens to before and after on the
/// scale, the split (just you two / in a group) and the ratings (Stage 08
/// answers, 9e). The name opens their page.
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

  /// A change this big reaches the end of the bar.
  static const double barScale = 3;

  @override
  State<PersonEffectRow> createState() => _PersonEffectRowState();
}

class _PersonEffectRowState extends State<PersonEffectRow> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final effect = widget.effect;
    final mood = effect.mood.value!;
    final colors = context.colors;
    final secondary = context.text.bodySmall?.copyWith(
      color: colors.textSecondary,
    );
    final tone = mood.change >= 0
        ? InsightColors.good(colors)
        : InsightColors.bad(colors);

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
                  style: context.text.titleMedium?.copyWith(
                    color: tone,
                    fontWeight: FontWeight.w600,
                  ),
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
        DivergingBar(value: mood.change, maxAbs: PersonEffectRow.barScale),
        Wrap(
          spacing: OrbitSpacing.sm,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              InsightTexts.basis(mood.count, group: mood.groupCount),
              style: secondary,
            ),
            ConfidenceMeter(insight: effect.mood),
          ],
        ),
        if (_open) ...[
          const SizedBox(height: OrbitSpacing.md),
          ScoreDumbbell(
            from: mood.averageBefore,
            to: mood.averageAfter,
            fromLabel: 'before ${InsightTexts.number(mood.averageBefore)}',
            toLabel: 'after ${InsightTexts.number(mood.averageAfter)}',
          ),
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
