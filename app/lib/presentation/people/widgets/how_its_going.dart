import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/insights/person_insights_watcher/person_insights_watcher_cubit.dart';
import 'package:orbit/application/interactions/person_interactions_watcher/person_interactions_watcher_cubit.dart';
import 'package:orbit/di/locator.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/insights/utils/insight_texts.dart';
import 'package:orbit/presentation/people/utils/insight_labels.dart';
import 'package:orbit/presentation/people/widgets/person_section.dart';
import 'package:orbit/presentation/people/widgets/rating_trend_view.dart';
import 'package:orbit_core/orbit_core.dart';

/// The profile's "How it's going": the trend of ratings, the effect on
/// your mood and your rhythm together, from the same engine as Insights
/// (Stage 09 answers). Left out until there is at least one interaction;
/// the recent interactions section already says when there is none.
class HowItsGoing extends StatelessWidget {
  const HowItsGoing({required this.person, super.key});

  final Person person;

  @override
  Widget build(BuildContext context) {
    final interactions = context.watch<PersonInteractionsWatcherCubit>().state;
    if (interactions.interactions.isEmpty) return const SizedBox.shrink();
    final insights = context.watch<PersonInsightsWatcherCubit>().state;
    final (effect, rhythm) = insights.maybeWhen(
      success: (effect, rhythm) => (effect, rhythm),
      orElse: () => (null, null),
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: OrbitSpacing.md),
      child: PersonSection(
        title: 'How it’s going',
        children: [
          RatingTrendView(
            trend: RatingTrend(
              interactions.interactions,
              now: LocalMoment.now(Locator.clock),
            ),
          ),
          if (effect != null) _EffectOnYou(effect: effect, name: person.name),
          if (rhythm != null) _Rhythm(rhythm: rhythm.rhythm),
        ],
      ),
    );
  }
}

class _EffectOnYou extends StatelessWidget {
  const _EffectOnYou({required this.effect, required this.name});

  final PersonEffect effect;
  final String name;

  @override
  Widget build(BuildContext context) {
    final secondary = context.text.bodySmall?.copyWith(
      color: context.colors.textSecondary,
    );
    final mood = effect.mood;
    final value = mood.value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Effect on you', style: context.text.labelLarge),
        const SizedBox(height: OrbitSpacing.xxs),
        if (value == null)
          Text(InsightLabels.effectNotYet(mood.count), style: secondary)
        else ...[
          Text(
            InsightLabels.effect(
              value,
              name,
              earlySign: mood.strength == InsightStrength.earlySign,
            ),
            style: context.text.bodyMedium,
          ),
          if (effect.moodSplit case final split?)
            Text(
              InsightTexts.split(split, (e) => InsightTexts.signed(e.change)),
              style: context.text.bodyMedium,
            ),
          Text(InsightLabels.effectBasis(value), style: secondary),
        ],
      ],
    );
  }
}

/// "You usually meet every ~10 days · last time 5 weeks ago", in the
/// accent when drifting (Stage 09 answers).
class _Rhythm extends StatelessWidget {
  const _Rhythm({required this.rhythm});

  final Insight<Rhythm> rhythm;

  static const double _iconSize = 16;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final value = rhythm.value;
    final secondary = context.text.bodySmall?.copyWith(
      color: colors.textSecondary,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Rhythm', style: context.text.labelLarge),
        const SizedBox(height: OrbitSpacing.xxs),
        if (value == null)
          Text(
            'Shows your usual rhythm once you’ve met on '
            '${InsightThresholds.rhythmMinInteractions} different days '
            '(${rhythm.count} so far).',
            style: secondary,
          )
        else
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (value.isDrifting) ...[
                Icon(
                  Icons.trending_down,
                  size: _iconSize,
                  color: colors.accent,
                ),
                const SizedBox(width: OrbitSpacing.xs),
              ],
              Expanded(
                child: Text(
                  '${InsightTexts.rhythm(value)}'
                  '${value.isDrifting ? ' · drifting' : ''}',
                  style: context.text.bodyMedium?.copyWith(
                    color: value.isDrifting ? colors.accent : null,
                  ),
                ),
              ),
            ],
          ),
      ],
    );
  }
}
