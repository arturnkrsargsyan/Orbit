import 'package:orbit_core/src/domain/insights/insight.dart';
import 'package:orbit_core/src/domain/insights/insight_thresholds.dart';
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

/// Follow-through overall and per person. Open plans don't count yet.
final class PlanFollowThrough {
  PlanFollowThrough._(this.overall, this.perPerson);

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
    return PlanFollowThrough._(insight(plans), {
      for (final entry in byPerson.entries) entry.key: insight(entry.value),
    });
  }

  final Insight<FollowThrough> overall;

  /// Everyone with a plan, by id.
  final Map<String, Insight<FollowThrough>> perPerson;
}
