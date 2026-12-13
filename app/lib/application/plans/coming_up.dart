import 'package:orbit_core/orbit_core.dart';

/// One line of "Coming up": a plan, or a birthday nobody has planned for
/// yet.
sealed class ComingUpItem {
  const ComingUpItem(this.sortDate);

  /// Where it falls: a plan's day or last day, a birthday's date.
  final LocalDate sortDate;
}

final class PlanComingUp extends ComingUpItem {
  const PlanComingUp(this.plan, super.sortDate);

  final Plan plan;
}

final class BirthdayComingUp extends ComingUpItem {
  const BirthdayComingUp(this.person, super.sortDate);

  final Person person;
}

/// What's ahead with your people, for Today and the Plans screen (vault:
/// Stage 07 answers). Plain calculation, so it can be tested without
/// widgets.
///
/// - **Still open:** open plans whose time has passed, oldest first.
/// - **Soon:** within [window] days: day plans and birthdays by date, a
///   month plan during its month, a year plan during its December.
/// - **Later:** every other open plan, by when it's due, someday last.
final class ComingUp {
  ComingUp({
    required List<Plan> openPlans,
    required Map<String, Person> people,
    required this.today,
  }) {
    final horizon = today.addDays(window);
    final planned = <(String, LocalDate)>{};
    final soon = <ComingUpItem>[];
    final stillOpen = <Plan>[];
    final later = <Plan>[];

    for (final plan in openPlans) {
      final when = plan.when;
      final start = when.start;
      final end = when.end;
      if (when.hasPassed(today)) {
        stillOpen.add(plan);
      } else if (start == null || end == null) {
        later.add(plan);
      } else if (_isSoon(when.kind, start, end)) {
        soon.add(PlanComingUp(plan, end));
        if (when.kind == PlanWhenKind.day) {
          for (final id in plan.personIds) {
            planned.add((id, start));
          }
        }
      } else {
        later.add(plan);
      }
    }

    // Birthdays of people still in your lists, unless already planned for.
    for (final person in people.values) {
      if (person.isArchived) continue;
      final next = person.birthday.nextAnniversary(today);
      if (next == null || next.isAfter(horizon)) continue;
      if (planned.contains((person.id, next))) continue;
      soon.add(BirthdayComingUp(person, next));
    }

    int byDate(ComingUpItem a, ComingUpItem b) {
      final order = a.sortDate.compareTo(b.sortDate);
      if (order != 0) return order;
      // A plan before a birthday on the same day; then by name or title.
      String key(ComingUpItem item) => switch (item) {
        PlanComingUp(:final plan) => '0${plan.title.toLowerCase()}',
        BirthdayComingUp(:final person) => '1${person.name.toLowerCase()}',
      };
      return key(a).compareTo(key(b));
    }

    this.soon = soon..sort(byDate);
    this.stillOpen = stillOpen
      ..sort((a, b) => a.when.end!.compareTo(b.when.end!));
    // By when each is due, like soon; someday last, oldest first.
    this.later = later
      ..sort((a, b) {
        final aEnd = a.when.end;
        final bEnd = b.when.end;
        if (aEnd == null || bEnd == null) {
          return aEnd == null && bEnd == null
              ? a.createdAt.compareTo(b.createdAt)
              : (aEnd == null ? 1 : -1);
        }
        return aEnd.compareTo(bEnd);
      });
  }

  /// How far ahead "soon" reaches (Stage 07 answers: 30 days).
  static const int window = 30;

  final LocalDate today;
  late final List<ComingUpItem> soon;
  late final List<Plan> stillOpen;
  late final List<Plan> later;

  bool get isEmpty => soon.isEmpty && stillOpen.isEmpty;

  /// What Today lists, in order: still open first (they need a decision),
  /// then what's soon.
  List<ComingUpItem> get forToday => [
    for (final plan in stillOpen) PlanComingUp(plan, plan.when.end!),
    ...soon,
  ];

  /// A day plan is soon within the window. A month plan is "now" once its
  /// month has begun, a year plan once its December has: that's when it's
  /// time to make them happen (Stage 07 answers).
  bool _isSoon(PlanWhenKind kind, LocalDate start, LocalDate end) =>
      switch (kind) {
        PlanWhenKind.day => !start.isAfter(today.addDays(window)),
        PlanWhenKind.month => !start.isAfter(today),
        PlanWhenKind.year => !LocalDate(end.year, 12, 1).isAfter(today),
        PlanWhenKind.someday => false,
      };
}
