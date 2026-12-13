import 'dart:async';
import 'dart:developer';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:orbit_core/orbit_core.dart';

part 'person_insights_watcher_cubit.freezed.dart';
part 'person_insights_watcher_state.dart';

/// One person's insights for their page: the effect on your mood (with the
/// group share and split) and your rhythm together. From the same engine
/// as the Insights tab, so the numbers match (Stage 09 answers).
@injectable
class PersonInsightsWatcherCubit extends Cubit<PersonInsightsWatcherState> {
  PersonInsightsWatcherCubit(this._data, this._clock)
    : super(const PersonInsightsWatcherState.inProgress());

  final IInsightDataRepository _data;
  final Clock _clock;
  StreamSubscription<Result<InsightData>>? _subscription;

  void start(String personId) {
    if (_subscription != null) return;
    _subscription = _data.watch().listen((result) {
      if (isClosed) return;
      result.match(
        (failure) {
          log('PersonInsightsWatcherCubit: ${failure.message}');
          emit(const PersonInsightsWatcherState.failure());
        },
        (data) {
          final withPerson = [
            for (final interaction in data.interactions)
              if (interaction.participantIds.contains(personId)) interaction,
          ];
          emit(
            PersonInsightsWatcherState.success(
              effect: PersonEffect.of(personId, withPerson, data.moods),
              rhythm: PersonRhythm.of(
                personId,
                withPerson,
                today: LocalMoment.now(_clock).date,
              ),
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
