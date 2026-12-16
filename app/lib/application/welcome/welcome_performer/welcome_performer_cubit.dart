import 'dart:developer';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:orbit_core/orbit_core.dart';

/// Notes that the welcome was shown, so it shows only once (vault: D038).
/// No state to show: the welcome just calls it.
@injectable
class WelcomePerformerCubit extends Cubit<void> {
  WelcomePerformerCubit(this._settings) : super(null);

  final ISettingsRepository _settings;

  /// Noted as soon as the welcome appears, not when it's finished: closing
  /// the app halfway through shouldn't bring it back.
  Future<void> markSeen() async {
    final result = await _settings.setWelcomeSeen();
    result.match((failure) => log('Welcome: ${failure.message}'), (_) {});
  }
}
