import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/router/app_router.gr.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/core/utils/date_labels.dart';
import 'package:orbit/presentation/insights/utils/insight_colors.dart';
import 'package:orbit_core/orbit_core.dart';

/// The week's standouts as small labelled values instead of sentences:
/// best and hardest day, who you saw most, the top mistake (9e).
class WeekHighlights extends StatelessWidget {
  const WeekHighlights({
    required this.summary,
    required this.people,
    super.key,
  });

  final WeeklySummary summary;
  final Map<String, Person> people;

  /// "Fri" fits beside the others on a narrow phone.
  static const int _shortDay = 3;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    String day(LocalDate date) =>
        DateLabels.weekdays[date.weekday - 1].substring(0, _shortDay);
    final best = summary.bestDay;
    final worst = summary.worstDay;
    final most = people[summary.mostSeen];
    final mistake = summary.topMistake;
    final items = [
      if (best != null)
        _Highlight(
          label: 'Best day',
          value: day(best),
          color: InsightColors.good(colors),
        ),
      if (worst != null)
        _Highlight(
          label: 'Hardest day',
          value: day(worst),
          color: InsightColors.bad(colors),
        ),
      if (most != null)
        _Highlight(
          label: 'Saw most',
          value: most.name,
          color: colors.accent,
          onTap: () => context.router.push(PersonRoute(personId: most.id)),
        ),
      if (mistake != null)
        _Highlight(
          label: 'Top mistake',
          value: mistake.label,
          color: InsightColors.often(colors, summary.mistakeCount),
        ),
    ];
    if (items.isEmpty) return const SizedBox.shrink();
    return Wrap(
      spacing: OrbitSpacing.lg,
      runSpacing: OrbitSpacing.sm,
      children: items,
    );
  }
}

class _Highlight extends StatelessWidget {
  const _Highlight({
    required this.label,
    required this.value,
    required this.color,
    this.onTap,
  });

  final String label;
  final String value;

  /// A dot of meaning beside the value; for a name, the name's colour.
  final Color color;
  final VoidCallback? onTap;

  static const double _dot = 8;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: context.text.labelSmall?.copyWith(color: colors.textSecondary),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (onTap == null) ...[
              Container(
                width: _dot,
                height: _dot,
                decoration: BoxDecoration(shape: BoxShape.circle, color: color),
              ),
              const SizedBox(width: OrbitSpacing.xs),
            ],
            Text(
              value,
              style: context.text.titleSmall?.copyWith(
                color: onTap == null ? null : color,
              ),
            ),
          ],
        ),
      ],
    );
    return onTap == null
        ? content
        : InkWell(borderRadius: OrbitRadii.smAll, onTap: onTap, child: content);
  }
}
