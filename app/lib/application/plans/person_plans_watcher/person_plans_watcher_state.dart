part of 'person_plans_watcher_cubit.dart';

enum PersonPlansStatus { inProgress, success, failure }

@freezed
abstract class PersonPlansWatcherState with _$PersonPlansWatcherState {
  const factory PersonPlansWatcherState({
    @Default(PersonPlansStatus.inProgress) PersonPlansStatus status,
    @Default(<Plan>[]) List<Plan> plans,
  }) = _PersonPlansWatcherState;

  const PersonPlansWatcherState._();

  /// Open plans by when they are due; someday last.
  List<Plan> get open => [
    for (final plan in plans)
      if (plan.isOpen) plan,
  ]..sort(_byWhen);

  /// Done and didn't-happen plans, most recently ended first.
  List<Plan> get history =>
      [
        for (final plan in plans)
          if (!plan.isOpen) plan,
      ]..sort(
        (a, b) =>
            (b.endedAt ?? b.createdAt).compareTo(a.endedAt ?? a.createdAt),
      );

  static int _byWhen(Plan a, Plan b) {
    final aEnd = a.when.end;
    final bEnd = b.when.end;
    if (aEnd == null || bEnd == null) {
      if (aEnd == null && bEnd == null) {
        return a.createdAt.compareTo(b.createdAt);
      }
      return aEnd == null ? 1 : -1;
    }
    return aEnd.compareTo(bEnd);
  }
}
