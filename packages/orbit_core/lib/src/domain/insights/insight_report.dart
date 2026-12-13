import 'package:orbit_core/src/domain/core/value_objects/local_date.dart';
import 'package:orbit_core/src/domain/core/value_objects/local_moment.dart';
import 'package:orbit_core/src/domain/insights/circle_funnel.dart';
import 'package:orbit_core/src/domain/insights/closer_wish.dart';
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
import 'package:orbit_core/src/domain/insights/rating_trend.dart';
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
    required this.followThroughIn,
    required this.circle,
    required this.closerWishes,
    required this.neverLogged,
    required this.lastWeek,
    required this.last7Days,
  });

  /// [neverLoggedMinCloseness] is the "never logged" filter (Stage 08
  /// answers: 7 and up unless you pick another).
  factory InsightReport.build(
    InsightData data, {
    required LocalMoment now,
    int neverLoggedMinCloseness = InsightThresholds.neverLoggedMinCloseness,
  }) {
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
      rhythms: [
        for (final person in active)
          if (withPerson(person).isNotEmpty)
            PersonRhythm.of(person.id, withPerson(person), today: today),
      ],
      frequencies: frequencies,
      mistakes: RecurringMistakes.of(interactions, today: today),
      moodTags: TagAverages.ofMoods(moods),
      interactionTags: TagAverages.ofInteractions(interactions),
      followThrough: PlanFollowThrough.of(data.plans),
      followThroughIn: {
        for (final range in PlanFollowThrough.ranges)
          range: PlanFollowThrough.within(
            data.plans,
            range,
            today: today,
            offset: now.offset,
          ),
      },
      circle: CircleFunnel.of(active, interactions, today: today),
      closerWishes: [
        for (final person in active)
          if ((person.desiredCloseness?.value ?? 0) > person.closeness.value)
            CloserWish(
              person: person,
              frequency: PersonFrequency.of(
                person.id,
                withPerson(person),
                today: today,
                period: InsightThresholds.wishRecentDays,
              ),
            ),
      ],
      neverLogged: [
        for (final person in active)
          if (withPerson(person).isEmpty &&
              person.closeness.value >= neverLoggedMinCloseness)
            person,
      ]..sort((a, b) => b.closeness.compareTo(a.closeness)),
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

  /// Plans made in each of [PlanFollowThrough.ranges].
  final Map<TrendRange, PlanFollowThrough> followThroughIn;

  /// Everyone you keep, narrowing to who you've seen lately.
  final CircleFunnel circle;
  final List<CloserWish> closerWishes;

  /// People at the chosen closeness or above with nothing logged, closest
  /// first.
  final List<Person> neverLogged;

  /// Monday–Sunday before this week.
  final Insight<WeeklySummary> lastWeek;
  final Insight<WeeklySummary> last7Days;

  /// Rhythms that are drifting, longest gap first.
  List<PersonRhythm> get drifting =>
      [
        for (final rhythm in rhythms)
          if (rhythm.rhythm.value?.isDrifting ?? false) rhythm,
      ]..sort(
        (a, b) => b.rhythm.value!.daysSinceLast.compareTo(
          a.rhythm.value!.daysSinceLast,
        ),
      );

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
