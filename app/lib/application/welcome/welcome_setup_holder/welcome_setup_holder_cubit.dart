import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:orbit/application/mood_widget/mood_widget.dart';
import 'package:orbit/application/mood_widget/widget_nudges.dart';
import 'package:orbit/application/mood_widget/widget_setup.dart';
import 'package:orbit/application/reminders/reminder_notifications.dart';
import 'package:orbit/application/reminders/reminder_nudges.dart';
import 'package:orbit/application/welcome/welcome_step.dart';
import 'package:orbit_core/orbit_core.dart';

part 'welcome_setup_holder_cubit.freezed.dart';
part 'welcome_setup_holder_state.dart';

/// The welcome's widget and reminders pages (vault: D043, D047). Each
/// offers its thing once at the start; "Not now" leaves the later
/// one-time suggestion as a second chance.
@injectable
class WelcomeSetupHolderCubit extends Cubit<WelcomeSetupHolderState> {
  WelcomeSetupHolderCubit(
    MoodWidget widget,
    ReminderNotifications notifications,
    this._setup,
    this._widgetNudges,
    this._reminderNudges,
  ) : super(
        // Known at once, so the pages don't change under the first frame.
        WelcomeSetupHolderState(
          widgetSupported: widget.isSupported,
          remindersSupported: notifications.isSupported,
        ),
      );

  final WidgetSetup _setup;
  final WidgetNudges _widgetNudges;
  final ReminderNudges _reminderNudges;

  Future<void> load() async {
    if (!state.widgetSupported) return;
    final canPin = await _setup.canPin();
    final needsAutostart = await _widgetNudges.needsAutostart();
    if (isClosed) return;
    emit(state.copyWith(canPin: canPin, needsAutostart: needsAutostart));
  }

  /// Asks the launcher to place it; the widget's own suggestion then has
  /// nothing left to say, and the Autostart reminder follows on Xiaomi.
  Future<void> addWidget() async {
    await _widgetNudges.markSuggested();
    await _setup.pin();
  }

  void setDaily({required bool on}) =>
      emit(state.copyWith.reminders(dailyOn: on));

  void setCheckIns({required bool on}) =>
      emit(state.copyWith.reminders(checkInsOn: on));

  void setFollowUp({required bool on}) =>
      emit(state.copyWith.reminders(followUpOn: on));

  /// Changes one of the daily times; a time already there is ignored.
  void changeDailyTime(ReminderTime from, ReminderTime to) {
    final times = state.reminders.dailyTimes;
    if (times.contains(to)) return;
    emit(
      state.copyWith.reminders(
        dailyTimes: [for (final t in times) t == from ? to : t]..sort(),
      ),
    );
  }

  /// The phone asks to allow notifications now; false if it doesn't.
  Future<bool> turnOnReminders() =>
      _reminderNudges.accept(choice: state.reminders);
}
