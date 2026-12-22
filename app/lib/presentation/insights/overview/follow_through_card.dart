import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/insights/utils/insight_texts.dart';
import 'package:orbit/presentation/insights/widgets/insight_card.dart';
import 'package:orbit/presentation/insights/widgets/kpi_tile.dart';
import 'package:orbit/presentation/people/utils/insight_labels.dart';
import 'package:orbit_core/orbit_core.dart';

/// How many of your plans happened, as one number (vault: D057).
class FollowThroughCard extends StatelessWidget {
  const FollowThroughCard({
    required this.range,
    required this.followThrough,
    super.key,
  });

  /// When the plans were made.
  final TrendRange range;
  final FollowThrough followThrough;

  @override
  Widget build(BuildContext context) {
    return InsightCard(
      title: 'Plans',
      meta: InsightLabels.rangeName(range),
      basis: InsightTexts.basis(followThrough.ended, noun: 'ended plan'),
      children: [
        KpiTile(
          label: 'Followed through',
          value: InsightTexts.percent(followThrough.rate),
        ),
      ],
    );
  }
}
