import 'package:orbit_core/src/domain/core/value_objects/local_date.dart';
import 'package:orbit_core/src/domain/core/value_objects/local_moment.dart';
import 'package:orbit_core/src/domain/insights/insight.dart';
import 'package:orbit_core/src/domain/insights/insight_data.dart';
import 'package:orbit_core/src/domain/insights/insight_thresholds.dart';
import 'package:orbit_core/src/domain/insights/mood_effect.dart';
import 'package:orbit_core/src/domain/insights/mood_over_time.dart';
import 'package:orbit_core/src/domain/insights/mood_patterns.dart';
import 'package:orbit_core/src/domain/insights/person_effect.dart';
import 'package:orbit_core/src/domain/insights/person_frequency.dart';
import 'package:orbit_core/src/domain/insights/person_rhythm.dart';
import 'package:orbit_core/src/domain/insights/plan_follow_through.dart';
import 'package:orbit_core/src/domain/insights/reach_out.dart';
import 'package:orbit_core/src/domain/insights/recurring_mistakes.dart';
import 'package:orbit_core/src/domain/insights/tag_averages.dart';
import 'package:orbit_core/src/domain/insights/weekly_summary.dart';
import 'package:orbit_core/src/domain/interactions/interaction.dart';
import 'package:orbit_core/src/domain/interactions/interaction_type.dart';
import 'package:orbit_core/src/domain/people/person.dart';

/// Every insight, worked out from one [InsightData] snapshot at [now]
/// (vault: Insights, Stage 08). Pure: same data and time, same report.
///
/// Per-person insights leave archived people out: they're out of your
/// lists, and their history stays on their own page.
final class InsightReport {
  InsightReport._({
    required this.today,
    required this.moodOverTime,
    required this.moodPatterns,
    required this.beforeAfter,
    required this.beforeAfterByType,
    required this.people,
    required this.rhythms,
    required this.frequencies,
    required this.mistakes,
    required this.moodTags,
    required this.interactionTags,
    required this.followThrough,
    required this.reachOut,
    required this.lastWeek,
    required this.last7Days,
  });

  factory InsightReport.build(InsightData data, {required LocalMoment now}) {
    final today = now.date;
    final moods = data.moods;
    final interactions = data.interactions;
    final active = [
      for (final person in data.people.values)
        if (!person.isArchived) person,
    ]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

    final byPerson = <String, List<Interaction>>{};
    for (final interaction in interactions) {
      for (final id in interaction.participantIds) {
        (byPerson[id] ??= []).add(interaction);
      }
    }
    List<Interaction> withPerson(Person p) => byPerson[p.id] ?? const [];

    Insight<MoodEffect> effect(Iterable<Interaction> of) {
      final result = MoodEffect.of(of, moods);
      return Insight.of(
        count: result.count,
        minCount: InsightThresholds.effectMin,
        confidentCount: InsightThresholds.effectConfident,
        compute: () => result,
      );
    }

    final people = [
      for (final person in active)
        if (withPerson(person).isNotEmpty)
          PersonEffect.of(person.id, withPerson(person), moods),
    ]..sort(_byEffect);

    final frequencies = [
      for (final person in active)
        if (withPerson(person).isNotEmpty)
          PersonFrequency.of(person.id, withPerson(person), today: today),
    ]..sort((a, b) => b.recent.compareTo(a.recent));

    final rhythms = [
      for (final person in active)
        if (withPerson(person).isNotEmpty)
          PersonRhythm.of(person.id, withPerson(person), today: today),
    ];

    return InsightReport._(
      today: today,
      moodOverTime: MoodOverTime.of(moods, today: today),
      moodPatterns: MoodPatterns.of(moods),
      beforeAfter: effect(interactions),
      beforeAfterByType: {
        for (final type in InteractionType.values)
          type: effect(interactions.where((i) => i.type == type)),
      },
      people: people,
      rhythms: rhythms,
      frequencies: frequencies,
      mistakes: RecurringMistakes.of(interactions, today: today),
      moodTags: TagAverages.ofMoods(moods),
      interactionTags: TagAverages.ofInteractions(interactions),
      followThrough: PlanFollowThrough.of(
        data.plans,
        today: today,
        offset: now.offset,
      ),
      reachOut: ReachOut.of(
        active,
        rhythms: rhythms,
        frequencyOf: (person) => PersonFrequency.of(
          person.id,
          withPerson(person),
          today: today,
          period: InsightThresholds.wishRecentDays,
        ),
      ),
      lastWeek: WeeklySummary.of(
        data,
        DateSpan.lastWeek(today),
        offset: now.offset,
      ),
      last7Days: WeeklySummary.of(
        data,
        DateSpan.last7Days(today),
        offset: now.offset,
      ),
    );
  }

  final LocalDate today;
  final MoodOverTime moodOverTime;
  final MoodPatterns moodPatterns;

  /// Your mood before and after interactions, everyone together; each
  /// interaction counts once.
  final Insight<MoodEffect> beforeAfter;

  /// The same per kind of interaction.
  final Map<InteractionType, Insight<MoodEffect>> beforeAfterByType;

  /// Everyone you've logged something with: who lifts you first, who
  /// drains you last, still-locked ones after.
  final List<PersonEffect> people;

  /// Everyone you've logged something with.
  final List<PersonRhythm> rhythms;

  /// Most seen in the last 30 days first.
  final List<PersonFrequency> frequencies;

  /// Most frequent first.
  final List<MistakeStat> mistakes;
  final List<TagAverage> moodTags;
  final List<TagAverage> interactionTags;
  final PlanFollowThrough followThrough;

  /// A few people to get in touch with, each with one reason.
  final List<ReachOut> reachOut;

  /// Monday–Sunday before this week.
  final Insight<WeeklySummary> lastWeek;
  final Insight<WeeklySummary> last7Days;

  /// Who you saw most in the last 30 days (ties included); empty when
  /// nobody.
  List<String> get mostSeen {
    final top = frequencies.firstOrNull?.recent ?? 0;
    if (top == 0) return const [];
    return [
      for (final f in frequencies)
        if (f.recent == top) f.personId,
    ];
  }

  static int _byEffect(PersonEffect a, PersonEffect b) {
    final aChange = a.mood.value?.change;
    final bChange = b.mood.value?.change;
    if (aChange == null || bChange == null) {
      if (aChange == null && bChange == null) return 0;
      return aChange == null ? 1 : -1;
    }
    return bChange.compareTo(aChange);
  }
}
