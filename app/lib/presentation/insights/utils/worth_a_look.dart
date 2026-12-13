import 'package:orbit_core/orbit_core.dart';

/// Something on Overview you might act on (Stage 09 answers).
sealed class WorthALook {
  const WorthALook();

  /// Drifting people first (longest gap first), then closer wishes going
  /// the wrong way, then mistakes noted again this week. Someone drifting
  /// and wished closer shows once, as drifting.
  static List<WorthALook> of(InsightReport report) {
    final drifting = report.drifting;
    final driftingIds = {for (final r in drifting) r.personId};
    return [
      for (final r in drifting) Drifting(r.personId, r.rhythm.value!),
      for (final wish in report.closerWishes)
        if (wish.frequency.isLessThanUsual ?? false)
          if (!driftingIds.contains(wish.person.id)) WishFading(wish),
      for (final mistake in report.mistakes)
        if (mistake.againThisWeek) MistakeAgain(mistake),
    ];
  }
}

final class Drifting extends WorthALook {
  const Drifting(this.personId, this.rhythm);

  final String personId;
  final Rhythm rhythm;
}

/// You want to be closer, but you've met less than usual lately.
final class WishFading extends WorthALook {
  const WishFading(this.wish);

  final CloserWish wish;
}

final class MistakeAgain extends WorthALook {
  const MistakeAgain(this.stat);

  final MistakeStat stat;
}
