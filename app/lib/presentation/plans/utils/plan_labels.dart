import 'package:orbit/presentation/core/utils/date_labels.dart';
import 'package:orbit_core/orbit_core.dart';

/// Words for plans, in one place so every screen says the same thing.
abstract final class PlanLabels {
  /// "Someday", "In 2027" ("By the end of 2026" in its own year), "March"
  /// ("March 2027" in another year), "Today", "Tomorrow" or "Sat, 14 Mar".
  static String when(PlanWhen when, LocalDate today) {
    final year = when.year;
    final month = when.month;
    final date = when.date;
    if (year == null) return 'Someday';
    if (month == null) {
      return year == today.year ? 'By the end of $year' : 'In $year';
    }
    if (date == null) {
      final name = DateLabels.months[month - 1];
      return year == today.year ? name : '$name $year';
    }
    return switch (today.daysUntil(date)) {
      0 => 'Today',
      1 => 'Tomorrow',
      _ => DateLabels.compactDate(date, today),
    };
  }

  /// Names as a short list: "Ani", "Ani and Ben", "Ani, Ben and Cleo".
  static String people(Iterable<String> names) {
    final list = names.toList();
    if (list.length < 2) return list.join();
    return '${list.sublist(0, list.length - 1).join(', ')} and ${list.last}';
  }

  /// How an ended plan went: neutral wording, nobody failed.
  static String status(PlanStatus status) => switch (status) {
    PlanStatus.open => 'Open',
    PlanStatus.done => 'Done',
    PlanStatus.didntHappen => 'Didn’t happen',
  };

  /// "Logged · went 8 of 10", or "Logged" without a rating.
  static String logged(Score? rating) => rating == null
      ? 'Logged'
      : 'Logged · went ${rating.value} of ${Score.max}';

  /// "Ani’s birthday", for a birthday nobody has planned for yet.
  static String birthday(String name) => '$name’s birthday';

  /// "in 5 days", "tomorrow", "today".
  static String inDays(int days) => switch (days) {
    0 => 'today',
    1 => 'tomorrow',
    _ => 'in $days days',
  };

  /// The person whose birthday a day plan falls on, if any: the plan then
  /// shows a cake (Stage 07 answers). Derived, never stored.
  static Person? birthdayOf(Plan plan, Map<String, Person> people) {
    final date = plan.when.date;
    if (date == null) return null;
    for (final id in plan.personIds) {
      final birthday = people[id]?.birthday;
      if (birthday != null &&
          birthday.day == date.day &&
          birthday.month == date.month) {
        return people[id];
      }
    }
    return null;
  }
}
