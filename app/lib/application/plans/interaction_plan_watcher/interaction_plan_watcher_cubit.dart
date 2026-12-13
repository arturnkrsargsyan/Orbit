import 'dart:async';
import 'dart:developer';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:orbit_core/orbit_core.dart';

/// The plan an interaction was logged for, if any: "From plan: …" on the
/// interaction form. Null until known, and when there is none.
@injectable
class InteractionPlanWatcherCubit extends Cubit<Plan?> {
  InteractionPlanWatcherCubit(this._plans) : super(null);

  final IPlanRepository _plans;
  StreamSubscription<Result<Plan?>>? _subscription;

  void start(String interactionId) {
    if (_subscription != null) return;
    _subscription = _plans.watchForInteraction(interactionId).listen((result) {
      if (isClosed) return;
      result.match(
        (failure) => log('InteractionPlanWatcherCubit: ${failure.message}'),
        emit,
      );
    });
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
