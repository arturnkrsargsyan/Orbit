import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:orbit/application/mood_widget/mood_widget.dart';
import 'package:orbit/application/mood_widget/widget_nudges.dart';
import 'package:orbit/application/mood_widget/widget_setup.dart';

part 'widget_setup_holder_cubit.freezed.dart';
part 'widget_setup_holder_state.dart';

/// Settings → Widget (vault: D043).
@injectable
class WidgetSetupHolderCubit extends Cubit<WidgetSetupHolderState> {
  WidgetSetupHolderCubit(this._widget, this._setup, this._nudges)
    : super(WidgetSetupHolderState(isSupported: _widget.isSupported));

  final MoodWidget _widget;
  final WidgetSetup _setup;
  final WidgetNudges _nudges;

  /// Reads where things stand; again after returning from the launcher or
  /// the Autostart page.
  Future<void> load() async {
    if (!_widget.isSupported) return;
    final canPin = await _setup.canPin();
    final onHomeScreen = await _setup.isOnHomeScreen();
    final autostart = await _setup.autostart();
    if (isClosed) return;
    emit(
      WidgetSetupHolderState(
        isSupported: true,
        isLoaded: true,
        canPin: canPin,
        onHomeScreen: onHomeScreen,
        autostart: autostart,
      ),
    );
  }

  /// Found it here: the one-time suggestion has nothing left to say.
  Future<void> pin() async {
    await _nudges.markSuggested();
    await _setup.pin();
  }

  Future<bool> openAutostart() => _setup.openAutostart();
}
