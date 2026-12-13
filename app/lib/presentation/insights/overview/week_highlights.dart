import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/router/app_router.gr.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/core/utils/date_labels.dart';
import 'package:orbit/presentation/insights/utils/insight_colors.dart';
import 'package:orbit/presentation/insights/widgets/person_link.dart';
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
    Widget plain(String text, Color dot) => _DotValue(text: text, dot: dot);
    final best = summary.bestDay;
    final worst = summary.worstDay;
    final most = [for (final id in summary.mostSeen) ?people[id]]
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    final mistake = summary.topMistake;
    final items = [
      if (best != null)
        _Highlight(
          label: 'Best day',
          value: plain(day(best), InsightColors.good(colors)),
        ),
      if (worst != null)
        _Highlight(
          label: 'Hardest day',
          value: plain(day(worst), InsightColors.bad(colors)),
        ),
      if (most.isNotEmpty) _Highlight(label: 'Saw most', value: _Names(most)),
      if (mistake != null)
        _Highlight(
          label: 'Top mistake',
          value: plain(
            mistake.label,
            InsightColors.often(colors, summary.mistakeCount),
          ),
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
  const _Highlight({required this.label, required this.value});

  final String label;
  final Widget value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: context.text.labelSmall?.copyWith(
            color: context.colors.textSecondary,
          ),
        ),
        value,
      ],
    );
  }
}

/// A value with a dot of meaning beside it.
class _DotValue extends StatelessWidget {
  const _DotValue({required this.text, required this.dot});

  final String text;
  final Color dot;

  static const double _dot = 8;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: _dot,
          height: _dot,
          decoration: BoxDecoration(shape: BoxShape.circle, color: dot),
        ),
        const SizedBox(width: OrbitSpacing.xs),
        Text(text, style: context.text.titleSmall),
      ],
    );
  }
}

/// Who you saw most, in the accent: one or two names, each opening their
/// page; more than that, "5 people", opening a sheet of them (owner, 9e).
class _Names extends StatelessWidget {
  const _Names(this.people);

  final List<Person> people;

  /// Two names still fit beside the other highlights.
  static const int _namesShown = 2;

  @override
  Widget build(BuildContext context) {
    final style = context.text.titleSmall?.copyWith(
      color: context.colors.accent,
    );
    Widget link(String text, VoidCallback onTap) => InkWell(
      borderRadius: OrbitRadii.smAll,
      onTap: onTap,
      child: Text(text, style: style),
    );
    if (people.length > _namesShown) {
      return link('${people.length} people', () => _showAll(context));
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (i, person) in people.indexed) ...[
          if (i > 0) Text(', ', style: style),
          link(
            person.name,
            () => context.router.push(PersonRoute(personId: person.id)),
          ),
        ],
      ],
    );
  }

  Future<void> _showAll(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    useSafeArea: true,
    isScrollControlled: true,
    builder: (sheet) => ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(
        OrbitSpacing.screen,
        0,
        OrbitSpacing.screen,
        OrbitSpacing.xl,
      ),
      children: [
        Text('Saw most', style: sheet.text.titleMedium),
        const SizedBox(height: OrbitSpacing.sm),
        for (final person in people)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: OrbitSpacing.xs),
            // The sheet closes as their page opens.
            child: PersonLink(
              person: person,
              onOpen: () => Navigator.pop(sheet),
            ),
          ),
      ],
    ),
  );
}
