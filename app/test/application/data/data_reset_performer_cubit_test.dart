import 'package:flutter_test/flutter_test.dart';
import 'package:orbit/application/data/data_reset_performer/data_reset_performer_cubit.dart';
import 'package:orbit_core/orbit_core.dart';
import 'package:orbit_core/testing.dart';

void main() {
  test('clears, or says it couldn’t', () async {
    final reset = FakeDataResetRepository();
    final cubit = DataResetPerformerCubit(reset);
    addTearDown(cubit.close);

    reset.failNext = const UnexpectedFailure('disk');
    await cubit.clearAll();
    expect(cubit.state, const DataResetPerformerState.failure());
    expect(reset.clears, 0);

    await cubit.clearAll();
    expect(cubit.state, const DataResetPerformerState.cleared());
    expect(reset.clears, 1);
  });
}
