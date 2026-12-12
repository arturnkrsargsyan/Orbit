import 'package:orbit/application/people/people_watcher/people_watcher_cubit.dart';

/// Wording for the People filters, shared by the sheet and the chips.
abstract final class PeopleFilterLabels {
  static const desiredGap = {
    DesiredGapFilter.closer: 'Want to be closer',
    DesiredGapFilter.distance: 'Want more distance',
    DesiredGapFilter.content: 'Happy as is',
  };

  static const lastContact = {
    LastContactFilter.notInTwoWeeks: 'Not in 2 weeks',
    LastContactFilter.notInAMonth: 'Not in a month',
    LastContactFilter.never: 'Never',
  };
}
