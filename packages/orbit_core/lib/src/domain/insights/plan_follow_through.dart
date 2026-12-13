import 'package:orbit_core/src/domain/core/value_objects/local_date.dart';
import 'package:orbit_core/src/domain/core/value_objects/local_moment.dart';
import 'package:orbit_core/src/domain/insights/insight.dart';
import 'package:orbit_core/src/domain/insights/insight_thresholds.dart';
import 'package:orbit_core/src/domain/insights/rating_trend.dart';
import 'package:orbit_core/src/domain/plans/plan.dart';
import 'package:orbit_core/src/domain/plans/plan_status.dart';

/// How ended plans ended: "you followed through on 7 of 9".
final class FollowThrough {
  const FollowThrough({required this.done, required this.didntHappen});

  final int done;
  final int didntHappen;

  int get ended => done + didntHappen;

  /// Done as a share of ended, 0–1.
  double get rate => ended == 0 ? 0 : done / ended;

  @override
  String toString() => '$done of $ended done';
}

/// Plans from made to logged: each step a share of the one before.
final class PlanFunnel {
  const PlanFunnel({
    required this.made,
    required this.ended,
    required this.done,
    required this.logged,
  });

  final int made;

  /// Done or didn't happen.
  final int ended;
  final int done;

  /// Done, and logged as an interaction.
  final int logged;
}

/// Follow-through overall and per person. Open plans don't count yet.
final class PlanFollowThrough {
  PlanFollowThrough._(this.overall, this.perPerson, this.funnel);

  /// The ranges the Plans card offers (9e follow-up): a funnel follows
  /// the plans made in it, so each step is a share of the one above.
  static const List<TrendRange> ranges = [
    TrendRange.month,
    TrendRange.threeMonths,
    TrendRange.year,
    TrendRange.all,
  ];

  /// [range] keeps plans made in it, by their local day.
  factory PlanFollowThrough.within(
    List<Plan> plans,
    TrendRange range, {
    required LocalDate today,
    required Duration offset,
  }) {
    final days = range.days;
    if (days == null) return PlanFollowThrough.of(plans);
    final start = today.addDays(1 - days);
    return PlanFollowThrough.of([
      for (final plan in plans)
        if (!LocalMoment(
          utc: plan.createdAt,
          offset: offset,
        ).date.isBefore(start))
          plan,
    ]);
  }

  factory PlanFollowThrough.of(List<Plan> plans) {
    FollowThrough count(Iterable<Plan> plans) => FollowThrough(
      done: plans.where((p) => p.status == PlanStatus.done).length,
      didntHappen: plans
          .where((p) => p.status == PlanStatus.didntHappen)
          .length,
    );
    Insight<FollowThrough> insight(Iterable<Plan> plans) {
      final result = count(plans);
      return Insight.of(
        count: result.ended,
        minCount: InsightThresholds.planFollowThroughMin,
        compute: () => result,
      );
    }

    final byPerson = <String, List<Plan>>{};
    for (final plan in plans) {
      for (final id in plan.personIds) {
        (byPerson[id] ??= []).add(plan);
      }
    }
    final all = count(plans);
    return PlanFollowThrough._(
      insight(plans),
      {for (final entry in byPerson.entries) entry.key: insight(entry.value)},
      PlanFunnel(
        made: plans.length,
        ended: all.ended,
        done: all.done,
        logged: plans
            .where(
              (p) => p.status == PlanStatus.done && p.interactionId != null,
            )
            .length,
      ),
    );
  }

  /// Made, ended, done, logged.
  final PlanFunnel funnel;

  final Insight<FollowThrough> overall;

  /// Everyone with a plan, by id.
  final Map<String, Insight<FollowThrough>> perPerson;
}
