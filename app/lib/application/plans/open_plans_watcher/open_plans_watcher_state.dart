part of 'open_plans_watcher_cubit.dart';

enum OpenPlansStatus { inProgress, success, failure }

@freezed
abstract class OpenPlansWatcherState with _$OpenPlansWatcherState {
  const factory OpenPlansWatcherState({
    @Default(OpenPlansStatus.inProgress) OpenPlansStatus status,
    @Default(<Plan>[]) List<Plan> plans,
    @Default(<String, Person>{}) Map<String, Person> people,
    @Default(false) bool plansLoaded,
    @Default(false) bool peopleLoaded,
  }) = _OpenPlansWatcherState;

  const OpenPlansWatcherState._();

  /// Sorted as of [today], which the screen passes in: it knows when the
  /// day changed (the app may stay open past midnight).
  ComingUp comingUp(LocalDate today) =>
      ComingUp(openPlans: plans, people: people, today: today);
}
