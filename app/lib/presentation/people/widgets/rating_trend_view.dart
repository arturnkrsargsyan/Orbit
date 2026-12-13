import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/people/utils/insight_labels.dart';
import 'package:orbit/presentation/people/widgets/rating_chart.dart';
import 'package:orbit_core/orbit_core.dart';

/// The trend: range chips, a one-line summary and the chart.
///
/// Stateful only for the picked range, which belongs to this visit: the
/// right span depends on the person, so it isn't remembered (Stage 06
/// answers). Until picked, the trend's own default applies.
class RatingTrendView extends StatefulWidget {
  const RatingTrendView({required this.trend, super.key});

  final RatingTrend trend;

  @override
  State<RatingTrendView> createState() => _RatingTrendViewState();
}

class _RatingTrendViewState extends State<RatingTrendView> {
  TrendRange? _picked;

  @override
  Widget build(BuildContext context) {
    final trend = widget.trend;
    if (!trend.canShow(TrendRange.all)) {
      return Text(
        InsightLabels.trendNotYet(trend.ratedCount),
        style: context.text.bodyMedium?.copyWith(
          color: context.colors.textSecondary,
        ),
      );
    }
    // A picked range can run out of ratings as time passes or entries are
    // deleted; then the default takes over again.
    final picked = _picked;
    final range = picked != null && trend.canShow(picked)
        ? picked
        : trend.defaultRange;
    final rated = trend.ratedIn(range);
    final days = range.days;
    final summary = InsightLabels.trendSummary(trend, range);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: OrbitSpacing.xs,
          runSpacing: OrbitSpacing.xs,
          children: [
            for (final option in TrendRange.values)
              ChoiceChip(
                label: Text(InsightLabels.rangeChip(option)),
                selected: option == range,
                // Too few ratings to draw a line in that span.
                onSelected: trend.canShow(option)
                    ? (_) => setState(() => _picked = option)
                    : null,
              ),
          ],
        ),
        const SizedBox(height: OrbitSpacing.md),
        Text(summary, style: context.text.bodyMedium),
        const SizedBox(height: OrbitSpacing.md),
        RatingChart(
          ratings: [for (final i in rated) (i.moment, i.rating!)],
          smoothed: trend.smoothed(range),
          from: days == null
              ? rated.first.moment.utc
              : trend.now.utc.subtract(Duration(days: days)),
          to: trend.now.utc,
          today: trend.now.date,
          semanticsLabel: summary,
        ),
      ],
    );
  }
}
