import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/insights/visuals/funnel_chart.dart';
import 'package:orbit/presentation/insights/widgets/insight_card.dart';
import 'package:orbit_core/orbit_core.dart';

/// Your circle narrowing to who you've seen lately: everyone you keep,
/// then seen in 90, 30 and 7 days (9e).
class CircleCard extends StatelessWidget {
  const CircleCard({required this.circle, super.key});

  final CircleFunnel circle;

  @override
  Widget build(BuildContext context) {
    return InsightCard(
      title: 'Your circle',
      meta: 'who you’ve seen',
      children: [
        FunnelChart(
          steps: [
            (label: 'Everyone', count: circle.people),
            (label: '${CircleFunnel.longDays} days', count: circle.seen90),
            (label: '${CircleFunnel.monthDays} days', count: circle.seen30),
            (label: 'This week', count: circle.seen7),
          ],
        ),
      ],
    );
  }
}
