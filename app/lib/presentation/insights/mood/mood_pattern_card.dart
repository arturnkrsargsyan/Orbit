import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/ui/charts/score_bar_chart.dart';
import 'package:orbit/presentation/insights/utils/insight_texts.dart';
import 'package:orbit/presentation/insights/widgets/insight_card.dart';
import 'package:orbit_core/orbit_core.dart';

/// Your average mood per time slot (time of day or weekday) as bars, with
/// the best and the lowest named. Slots with too few moods stay empty.
class MoodPatternCard<K> extends StatelessWidget {
  const MoodPatternCard({
    required this.title,
    required this.insight,
    required this.keys,
    required this.label,
    required this.phrase,
    super.key,
  });

  final String title;
  final Insight<MoodBuckets<K>> insight;

  /// Every slot, in order, shown or not.
  final List<K> keys;

  /// Under a bar: "Morning", "Mon".
  final String Function(K) label;

  /// In a sentence: "in the morning", "on Mondays".
  final String Function(K) phrase;

  @override
  Widget build(BuildContext context) {
    final buckets = insight.value!;
    final best = buckets.best;
    final worst = buckets.worst;
    String at(K key) =>
        '${phrase(key)} (${InsightTexts.number(buckets.buckets[key]!.average)})';
    final sentence = best == null || worst == null
        ? 'Not enough moods in more than one slot to compare yet.'
        : 'You tend to feel best ${at(best)} and lowest ${at(worst)}.';

    return InsightCard(
      title: title,
      basis: 'Based on moods on ${InsightTexts.count(insight.count, 'day')}',
      children: [
        Text(sentence, style: context.text.bodyMedium),
        ScoreBarChart(
          semanticsLabel: sentence,
          bars: [
            for (final key in keys)
              ScoreBar(
                label(key),
                buckets.buckets[key]?.average,
                buckets.buckets[key] == null
                    ? ''
                    : InsightTexts.count(buckets.buckets[key]!.count, 'mood'),
              ),
          ],
        ),
      ],
    );
  }
}
