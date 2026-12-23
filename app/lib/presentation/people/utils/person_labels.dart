import 'package:orbit/presentation/core/utils/date_labels.dart';
import 'package:orbit_core/orbit_core.dart';

/// Wording about a person that more than one screen shows.
abstract final class PersonLabels {
  /// A birthday this many days away or closer counts as "soon": a week is
  /// enough time to call or plan something.
  static const int birthdaySoonDays = 7;

  /// Days until the next birthday when it is within [birthdaySoonDays]
  /// (0 = today), otherwise null.
  static int? daysToBirthday(PartialDate birthday, LocalDate today) {
    final next = birthday.nextAnniversary(today);
    if (next == null) return null;
    final days = today.daysUntil(next);
    return days <= birthdaySoonDays ? days : null;
  }

  /// "Birthday today", "Birthday tomorrow", "Birthday in 3 days".
  static String birthdaySoon(int days) => switch (days) {
    0 => 'Birthday today',
    1 => 'Birthday tomorrow',
    _ => 'Birthday in $days days',
  };

  /// "14 March · turns 31 in 3 days", "14 March · 30 years old", or just
  /// "14 March" without a year. For a birthday without its day, see
  /// [_birthdayWithoutDay].
  static String birthday(PartialDate birthday, LocalDate today) {
    if (birthday.day == null) return _birthdayWithoutDay(birthday, today);
    final date = DateLabels.partialDate(
      PartialDate(day: birthday.day, month: birthday.month),
    );
    final age = birthday.yearsOn(today);
    if (age == null) return date;
    final soon = daysToBirthday(birthday, today);
    if (soon != null && soon > 0) {
      return '$date · turns ${age + 1} ${soon == 1 ? 'tomorrow' : 'in $soon days'}';
    }
    return '$date · ${_yearsOld(age)}';
  }

  /// "March", "1990 · turns 36 this year", "March 1990 · 36 years old".
  ///
  /// Within the year (or the month) of the birthday you can't tell whether
  /// it has been already, so it says what they turn instead of guessing an
  /// age that may be one off.
  static String _birthdayWithoutDay(PartialDate birthday, LocalDate today) {
    final date = DateLabels.partialDate(birthday);
    final PartialDate(:month, :year) = birthday;
    if (year == null) return date;
    if (month == null || month == today.month) {
      final turning = today.year - year;
      final period = month == null ? 'year' : 'month';
      return turning > 0 ? '$date · turns $turning this $period' : date;
    }
    final age = birthday.yearsOn(today);
    return age == null ? date : '$date · ${_yearsOld(age)}';
  }

  static String _yearsOld(int age) =>
      '${age == 1 ? '1 year' : '$age years'} old';

  /// "June 2019 · known for 6 years"; without a year only the date.
  static String metDate(PartialDate met, LocalDate today) {
    final date = DateLabels.partialDate(met);
    final years = met.yearsOn(today);
    if (years == null) return date;
    final known = years < 1
        ? 'known for less than a year'
        : 'known for ${years == 1 ? '1 year' : '$years years'}';
    return '$date · $known';
  }

  /// How [desired] closeness compares with [closeness], or null when not
  /// set (D028).
  static String? closenessGap(Score closeness, Score? desired) {
    if (desired == null) return null;
    final now = closeness.value;
    final wish = desired.value;
    if (wish > now) return 'Would like to be closer ($wish)';
    if (wish < now) return 'Would like more distance ($wish)';
    return 'Happy as you are';
  }
}
