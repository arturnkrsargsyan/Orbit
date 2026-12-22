import 'package:orbit_core/orbit_core.dart';

/// Wording for the People filters, shared by the sheet and the chips.
abstract final class PeopleFilterLabels {
  static const desiredGap = {
    DesiredGapFilter.closer: 'Want to be closer',
    DesiredGapFilter.distance: 'Want more distance',
    DesiredGapFilter.content: 'Happy as is',
  };

  static const lastSeen = {
    LastSeenFilter.lastMonth: 'In the last month',
    LastSeenFilter.notInAMonth: 'Not in a month',
    LastSeenFilter.notInThreeMonths: 'Not in 3 months',
    LastSeenFilter.never: 'Never',
  };
}
