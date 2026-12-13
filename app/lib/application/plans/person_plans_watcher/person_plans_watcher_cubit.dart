import 'dart:async';
import 'dart:developer';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:orbit_core/orbit_core.dart';

part 'person_plans_watcher_cubit.freezed.dart';
part 'person_plans_watcher_state.dart';

/// Every plan with one person, for their page: open ones, then history.
@injectable
class PersonPlansWatcherCubit extends Cubit<PersonPlansWatcherState> {
  PersonPlansWatcherCubit(this._plans) : super(const PersonPlansWatcherState());

  final IPlanRepository _plans;
  StreamSubscription<Result<List<Plan>>>? _subscription;

  void start(String personId) {
    if (_subscription != null) return;
    _subscription = _plans.watchForPerson(personId).listen((result) {
      if (isClosed) return;
      result.match(
        (failure) {
          log('PersonPlansWatcherCubit: ${failure.message}');
          emit(state.copyWith(status: PersonPlansStatus.failure));
        },
        (plans) => emit(
          state.copyWith(plans: plans, status: PersonPlansStatus.success),
        ),
      );
    });
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
