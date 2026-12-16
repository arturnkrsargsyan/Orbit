import 'dart:developer';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:orbit_core/orbit_core.dart';

part 'data_reset_performer_cubit.freezed.dart';
part 'data_reset_performer_state.dart';

/// Deletes everything you logged, for a fresh start. Appearance and
/// backup reminders stay (vault: D038).
@injectable
class DataResetPerformerCubit extends Cubit<DataResetPerformerState> {
  DataResetPerformerCubit(this._dataReset)
    : super(const DataResetPerformerState.initial());

  final IDataResetRepository _dataReset;

  Future<void> clearAll() async {
    if (state is _InProgress) return;
    emit(const DataResetPerformerState.inProgress());
    final result = await _dataReset.clearAll();
    if (isClosed) return;
    result.match((failure) {
      log('Clear all: ${failure.message}');
      emit(const DataResetPerformerState.failure());
    }, (_) => emit(const DataResetPerformerState.cleared()));
  }
}
