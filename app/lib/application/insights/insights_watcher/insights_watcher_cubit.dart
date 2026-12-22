import 'dart:async';
import 'dart:developer';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:orbit_core/orbit_core.dart';

part 'insights_watcher_cubit.freezed.dart';
part 'insights_watcher_state.dart';

/// Every insight, kept up to date as you log (vault: Stage 08). The
/// engine is in core; this only feeds it data and the time.
@injectable
class InsightsWatcherCubit extends Cubit<InsightsWatcherState> {
  InsightsWatcherCubit(this._data, this._clock)
    : super(const InsightsWatcherState());

  final IInsightDataRepository _data;
  final Clock _clock;
  StreamSubscription<Result<InsightData>>? _subscription;

  void start() {
    if (_subscription != null) return;
    _subscription = _data.watch().listen((result) {
      if (isClosed) return;
      result.match(
        (failure) {
          log('InsightsWatcherCubit: ${failure.message}');
          emit(state.copyWith(status: InsightsStatus.failure));
        },
        (data) {
          emit(
            state.copyWith(
              status: InsightsStatus.success,
              data: data,
              report: InsightReport.build(data, now: LocalMoment.now(_clock)),
            ),
          );
        },
      );
    });
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
