import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/insights/mood_effect_watcher/mood_effect_watcher_cubit.dart';
import 'package:orbit/application/insights/rating_trend.dart';
import 'package:orbit/application/interactions/person_interactions_watcher/person_interactions_watcher_cubit.dart';
import 'package:orbit/di/locator.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/people/utils/insight_labels.dart';
import 'package:orbit/presentation/people/widgets/person_section.dart';
import 'package:orbit/presentation/people/widgets/rating_trend_view.dart';
import 'package:orbit_core/orbit_core.dart';

/// The profile's "How it's going": the trend of ratings and the effect on
/// your mood. Left out until there is at least one interaction; the recent
/// interactions section already says when there is none.
class HowItsGoing extends StatelessWidget {
  const HowItsGoing({required this.person, super.key});

  final Person person;

  @override
  Widget build(BuildContext context) {
    final interactions = context.watch<PersonInteractionsWatcherCubit>().state;
    if (interactions.interactions.isEmpty) return const SizedBox.shrink();
    final effect = context.select<MoodEffectWatcherCubit, MoodEffect?>(
      (cubit) => cubit.state.whenOrNull(success: (effect) => effect),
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
        ],
      ),
    );
  }
}

class _EffectOnYou extends StatelessWidget {
  const _EffectOnYou({required this.effect, required this.name});

  final MoodEffect effect;
  final String name;

  @override
  Widget build(BuildContext context) {
    final secondary = context.text.bodySmall?.copyWith(
      color: context.colors.textSecondary,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Effect on you', style: context.text.labelLarge),
        const SizedBox(height: OrbitSpacing.xxs),
        if (effect.isEnough) ...[
          Text(
            InsightLabels.effect(effect, name),
            style: context.text.bodyMedium,
          ),
          Text(InsightLabels.effectBasis(effect), style: secondary),
        ] else
          Text(InsightLabels.effectNotYet(effect), style: secondary),
      ],
    );
  }
}
