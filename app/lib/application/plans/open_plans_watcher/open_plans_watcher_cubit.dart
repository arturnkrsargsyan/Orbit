import 'dart:async';
import 'dart:developer';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:orbit/application/plans/coming_up.dart';
import 'package:orbit_core/orbit_core.dart';

part 'open_plans_watcher_cubit.freezed.dart';
part 'open_plans_watcher_state.dart';

/// Open plans and everyone's birthdays, sorted into "Coming up" for Today
/// and the Plans screen.
@injectable
class OpenPlansWatcherCubit extends Cubit<OpenPlansWatcherState> {
  OpenPlansWatcherCubit(this._plans, this._people)
    : super(const OpenPlansWatcherState());

  final IPlanRepository _plans;
  final IPersonRepository _people;
  StreamSubscription<Result<List<Plan>>>? _subscription;
  StreamSubscription<Result<List<Person>>>? _peopleSubscription;

  void start() {
    if (_subscription != null) return;
    _subscription = _plans.watchOpen().listen((result) {
      if (isClosed) return;
      result.match(
        _fail,
        (plans) => emit(
          state.copyWith(
            plans: plans,
            plansLoaded: true,
            status: state.peopleLoaded ? OpenPlansStatus.success : state.status,
          ),
        ),
      );
    });
    // Archived people too: their plans still name them.
    _peopleSubscription = _people.watchAll(includeArchived: true).listen((
      result,
    ) {
      if (isClosed) return;
      result.match(
        _fail,
        (people) => emit(
          state.copyWith(
            people: {for (final p in people) p.id: p},
            peopleLoaded: true,
            status: state.plansLoaded ? OpenPlansStatus.success : state.status,
          ),
        ),
      );
    });
  }

  void _fail(Failure failure) {
    log('OpenPlansWatcherCubit: ${failure.message}');
    emit(state.copyWith(status: OpenPlansStatus.failure));
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    await _peopleSubscription?.cancel();
    return super.close();
  }
}
