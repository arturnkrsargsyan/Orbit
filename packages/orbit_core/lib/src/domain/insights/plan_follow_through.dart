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

/// Your follow-through on plans as one number (vault: D057). Open plans
/// don't count yet.
final class PlanFollowThrough {
  const PlanFollowThrough._(this.range, this.result);

  /// Plans made in the last 3 months say how you are now. Where too few of
  /// those have ended, all of them.
  factory PlanFollowThrough.of(
    List<Plan> plans, {
    required LocalDate today,
    required Duration offset,
  }) {
    final start = today.addDays(1 - _recent.days!);
    final recent = _count([
      for (final plan in plans)
        if (!LocalMoment(
          utc: plan.createdAt,
          offset: offset,
        ).date.isBefore(start))
          plan,
    ]);
    return recent.isLocked
        ? PlanFollowThrough._(TrendRange.all, _count(plans))
        : PlanFollowThrough._(_recent, recent);
  }

  static const TrendRange _recent = TrendRange.threeMonths;

  /// When the plans in [result] were made.
  final TrendRange range;
  final Insight<FollowThrough> result;

  static Insight<FollowThrough> _count(List<Plan> plans) {
    final counted = FollowThrough(
      done: plans.where((p) => p.status == PlanStatus.done).length,
      didntHappen: plans
          .where((p) => p.status == PlanStatus.didntHappen)
          .length,
    );
    return Insight.of(
      count: counted.ended,
      minCount: InsightThresholds.planFollowThroughMin,
      compute: () => counted,
    );
  }
}
