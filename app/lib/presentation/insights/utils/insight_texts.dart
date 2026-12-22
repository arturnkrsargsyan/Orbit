import 'package:orbit_core/orbit_core.dart';

/// Small pieces of wording shared by the Insights tabs and the person page.
/// Says what happened and how much is behind it, never a cause (vault:
/// Product, "Honest insights").
abstract final class InsightTexts {
  /// Gaps up to this many days read in days, longer ones in weeks: "12
  /// days" is clearer than "2 weeks", "5 weeks" than "35 days".
  static const int _daysUpTo = 13;

  static const int _daysPerWeek = 7;

  /// One decimal, the way averages read naturally: "7.2", "6.0".
  static String number(double value) => value.toStringAsFixed(1);

  /// "+1.2", "−0.4", with a real minus sign.
  static String signed(double value) =>
      '${value < 0 ? '−' : '+'}${number(value.abs())}';

  /// "1 interaction", "3 interactions".
  static String count(int n, String noun, [String? plural]) =>
      n == 1 ? '1 $noun' : '$n ${plural ?? '${noun}s'}';

  /// "Based on 6 interactions · 4 in a group" (Stage 08 answers: the group
  /// share is shown honestly).
  static String basis(int n, {String noun = 'interaction', int group = 0}) =>
      'Based on ${count(n, noun)}${group > 0 ? ' · $group in a group' : ''}';

  /// [basis] for a mood effect, with how many had no mood before: "3 of 7
  /// compared with your usual mood" (vault: D052).
  static String effectBasis(MoodEffect effect) => [
    basis(effect.count, group: effect.groupCount),
    ?usualShare(effect),
  ].join(' · ');

  /// Null when every interaction had a mood just before it.
  static String? usualShare(MoodEffect effect) => effect.usualCount == 0
      ? null
      : '${effect.usualCount} of ${effect.count} compared with your usual '
            'mood';

  /// What an interaction needs to count towards a mood effect.
  static const String effectNeeds =
      'a mood after, and one before or your usual mood to compare';

  /// "10 days", "5 weeks".
  static String span(int days) => days <= _daysUpTo
      ? count(days, 'day')
      : count(days ~/ _daysPerWeek, 'week');

  /// "today", "yesterday", "5 weeks ago".
  static String ago(int days) => switch (days) {
    0 => 'today',
    1 => 'yesterday',
    _ => '${span(days)} ago',
  };

  /// "You usually meet every ~10 days · last time 5 weeks ago".
  static String rhythm(Rhythm rhythm) =>
      'You usually meet every ~${span(rhythm.usualGapDays)} · '
      'last time ${ago(rhythm.daysSinceLast)}';

  /// Why someone is on the Reach out card. Both gaps in days, so they
  /// compare at a glance: "Usually every 9 days, now 31".
  static String reachOut(ReachOut item) => switch (item) {
    ReachOutDrifting(:final rhythm) =>
      rhythm.usualGapDays == 1
          ? 'Usually every day, now ${rhythm.daysSinceLast} days'
          : 'Usually every ${rhythm.usualGapDays} days, '
                'now ${rhythm.daysSinceLast}',
    ReachOutSeeingLess(:final frequency) =>
      'You’d like to be closer · met ${frequency.recent}× in '
          '${frequency.period} days',
    ReachOutNotLogged(:final person) =>
      'Closeness ${person.closeness.value} · nothing logged yet',
  };

  /// "Just you two: +1.0 · In a group: +2.5" (Stage 08 answers).
  static String split<T>(Split<T> split, String Function(T) value) =>
      'Just you two: ${value(split.oneOnOne)} · '
      'In a group: ${value(split.group)}';

  /// Under a bar: "Morning".
  static String dayPart(DayPart part) => switch (part) {
    DayPart.morning => 'Morning',
    DayPart.afternoon => 'Afternoon',
    DayPart.evening => 'Evening',
    DayPart.night => 'Night',
  };

  /// In a sentence: "in the morning", "at night".
  static String inDayPart(DayPart part) => switch (part) {
    DayPart.night => 'at night',
    _ => 'in the ${dayPart(part).toLowerCase()}',
  };

  /// "78%".
  static String percent(double share) => '${(share * 100).round()}%';
}
