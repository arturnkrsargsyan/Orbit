import 'package:orbit_core/src/domain/core/value_objects/local_date.dart';
import 'package:orbit_core/src/domain/core/value_objects/local_moment.dart';
import 'package:orbit_core/src/domain/insights/insight.dart';
import 'package:orbit_core/src/domain/insights/insight_data.dart';
import 'package:orbit_core/src/domain/insights/insight_thresholds.dart';
import 'package:orbit_core/src/domain/insights/mood_over_time.dart';
import 'package:orbit_core/src/domain/interactions/interaction.dart';
import 'package:orbit_core/src/domain/plans/plan_status.dart';
import 'package:orbit_core/src/domain/tags/tag.dart';

/// A run of days, both ends included.
final class DateSpan {
  const DateSpan(this.start, this.end);

  /// Last Monday to Sunday, before this week (Stage 08 answers: weeks
  /// start on Monday).
  factory DateSpan.lastWeek(LocalDate today) {
    final start = today.startOfWeek.addDays(-DateTime.daysPerWeek);
    return DateSpan(start, start.addDays(DateTime.daysPerWeek - 1));
  }

  /// The last 7 days, today included.
  factory DateSpan.last7Days(LocalDate today) =>
      DateSpan(today.addDays(1 - DateTime.daysPerWeek), today);

  final LocalDate start;
  final LocalDate end;

  int get days => start.daysUntil(end) + 1;

  /// The same length just before: for "than the week before".
  DateSpan get previous => DateSpan(start.addDays(-days), start.addDays(-1));

  bool contains(LocalDate date) => !date.isBefore(start) && !date.isAfter(end);

  @override
  String toString() => '$start – $end';
}

/// The numbers behind a week's summary. The sentences are written in the
/// app from fixed templates (vault: D014 Insight rules).
final class WeeklySummary {
  const WeeklySummary({
    required this.span,
    required this.mood,
    required this.previousMood,
    required this.bestDay,
    required this.worstDay,
    required this.interactionCount,
    required this.peopleSeen,
    required this.mostSeen,
    required this.bestInteraction,
    required this.mistakeCount,
    required this.topMistake,
    required this.plansDone,
    this.previousInteractionCount = 0,
    this.previousPeopleSeen = 0,
  });

  /// Locked unless the span has a few moods or an interaction. [offset]
  /// places plans' end times on local days.
  static Insight<WeeklySummary> of(
    InsightData data,
    DateSpan span, {
    required Duration offset,
  }) {
    final moods = [
      for (final mood in data.moods)
        if (span.contains(mood.moment.date)) mood,
    ];
    final previous = span.previous;
    final interactions = [
      for (final interaction in data.interactions)
        if (span.contains(interaction.moment.date)) interaction,
    ];
    return Insight.when(
      enough:
          moods.length >= InsightThresholds.weeklyMinMoods ||
          interactions.length >= InsightThresholds.weeklyMinInteractions,
      count: moods.length + interactions.length,
      minCount: InsightThresholds.weeklyMinMoods,
      compute: () {
        final byDay = <LocalDate, MoodAverage>{
          for (final date in {for (final m in moods) m.moment.date})
            date: MoodAverage.of(moods.where((m) => m.moment.date == date))!,
        };
        LocalDate? extreme(bool Function(double, double) wins) =>
            byDay.length < 2
            ? null
            : byDay.entries
                  .reduce(
                    (a, b) => wins(b.value.average, a.value.average) ? b : a,
                  )
                  .key;

        final seen = <String, int>{};
        for (final interaction in interactions) {
          for (final id in interaction.participantIds) {
            seen[id] = (seen[id] ?? 0) + 1;
          }
        }
        final top = seen.values.fold(0, (a, b) => a > b ? a : b);
        final most = {
          for (final MapEntry(:key, :value) in seen.entries)
            if (value == top) key,
        };
        // Everyone seen once says nothing about "most".
        final saysNothing = top == 1 && most.length > 1;

        final rated = [
          for (final i in interactions)
            if (i.rating != null) i,
        ];
        final mistakes = <String, (Tag, int)>{};
        for (final interaction in interactions) {
          for (final tag in interaction.mistakeTags) {
            mistakes[tag.id] = (tag, (mistakes[tag.id]?.$2 ?? 0) + 1);
          }
        }
        final topMistake = mistakes.values.isEmpty
            ? null
            : mistakes.values.reduce((a, b) => b.$2 > a.$2 ? b : a).$1;

        final before = [
          for (final interaction in data.interactions)
            if (previous.contains(interaction.moment.date)) interaction,
        ];
        return WeeklySummary(
          span: span,
          previousInteractionCount: before.length,
          previousPeopleSeen: {
            for (final interaction in before) ...interaction.participantIds,
          }.length,
          mood: MoodAverage.of(moods),
          previousMood: MoodAverage.of(
            data.moods.where((m) => previous.contains(m.moment.date)),
          ),
          bestDay: extreme((a, b) => a > b),
          worstDay: extreme((a, b) => a < b),
          interactionCount: interactions.length,
          peopleSeen: seen.keys.toSet(),
          mostSeen: saysNothing ? const {} : most,
          bestInteraction: rated.isEmpty
              ? null
              : rated.reduce(
                  (a, b) => b.rating!.value > a.rating!.value ? b : a,
                ),
          mistakeCount: mistakes.values.fold(0, (sum, m) => sum + m.$2),
          topMistake: topMistake,
          plansDone: data.plans.where((plan) {
            final ended = plan.endedAt;
            return plan.status == PlanStatus.done &&
                ended != null &&
                span.contains(LocalMoment(utc: ended, offset: offset).date);
          }).length,
        );
      },
    );
  }

  final DateSpan span;

  /// Null without moods in the span.
  final MoodAverage? mood;

  /// The span before, for "better than the week before".
  final MoodAverage? previousMood;

  /// Null with moods on fewer than two days.
  final LocalDate? bestDay;
  final LocalDate? worstDay;
  final int interactionCount;
  final Set<String> peopleSeen;

  /// Who you saw most: everyone tied at the top. Empty when nobody was
  /// seen, or everyone just once.
  final Set<String> mostSeen;

  /// The highest rated interaction, if any was rated.
  final Interaction? bestInteraction;

  /// Mistakes noted, counting each time.
  final int mistakeCount;
  final Tag? topMistake;
  final int plansDone;

  /// The span before, for the change chips.
  final int previousInteractionCount;
  final int previousPeopleSeen;
}
