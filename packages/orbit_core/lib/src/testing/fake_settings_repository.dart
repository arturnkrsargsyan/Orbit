import 'dart:async';

import 'package:fpdart/fpdart.dart';
import 'package:orbit_core/src/domain/core/result.dart';
import 'package:orbit_core/src/domain/people/people_sort.dart';
import 'package:orbit_core/src/domain/reminders/reminder_settings.dart';
import 'package:orbit_core/src/domain/settings/appearance.dart';
import 'package:orbit_core/src/domain/settings/i_settings_repository.dart';
import 'package:orbit_core/src/domain/settings/sync_on_open.dart';
import 'package:orbit_core/src/domain/settings/widget_prompts.dart';

/// An in-memory [ISettingsRepository].
class FakeSettingsRepository implements ISettingsRepository {
  FakeSettingsRepository({
    this._theme = ThemePreference.system,
    this.peopleSort = PeopleSort.name,
    this.mapLegendOpen = true,
    this.welcomeSeen = true,
    this.syncOnOpen = SyncOnOpen.ask,
    this.widgetPrompts = const WidgetPrompts(),
    this.reminders = const ReminderSettings(),
  });

  /// The mood reminders.
  ReminderSettings reminders;

  /// What was already said about the home-screen widget.
  WidgetPrompts widgetPrompts;

  /// The phone's choice about syncing on open.
  SyncOnOpen syncOnOpen;

  /// Seen by default, so tests start at Today unless they ask for the
  /// welcome.
  bool welcomeSeen;

  ThemePreference _theme;

  /// The saved People order.
  PeopleSort peopleSort;

  /// Whether the map's legend is open.
  bool mapLegendOpen;
  final _changes = StreamController<ThemePreference>.broadcast();

  /// What was saved last.
  ThemePreference get savedTheme => _theme;

  @override
  FutureResult<ThemePreference> getThemePreference() async => Right(_theme);

  @override
  /// A controller, not `async*`: cancelling must complete.
  Stream<ThemePreference> watchThemePreference() {
    late final StreamController<ThemePreference> controller;
    StreamSubscription<ThemePreference>? changes;
    controller = StreamController<ThemePreference>(
      onListen: () {
        changes = _changes.stream.listen(controller.add);
        controller.add(_theme);
      },
      onCancel: () async {
        await changes?.cancel();
        await controller.close();
      },
    );
    return controller.stream;
  }

  @override
  FutureResult<Unit> setThemePreference(ThemePreference preference) async {
    _theme = preference;
    _changes.add(preference);
    return const Right(unit);
  }

  @override
  FutureResult<PeopleSort> getPeopleSort() async => Right(peopleSort);

  @override
  FutureResult<Unit> setPeopleSort(PeopleSort sort) async {
    peopleSort = sort;
    return const Right(unit);
  }

  @override
  FutureResult<bool> getMapLegendOpen() async => Right(mapLegendOpen);

  @override
  FutureResult<Unit> setMapLegendOpen({required bool open}) async {
    mapLegendOpen = open;
    return const Right(unit);
  }

  Future<void> dispose() => _changes.close();

  @override
  FutureResult<bool> getWelcomeSeen() async => Right(welcomeSeen);

  @override
  FutureResult<Unit> setWelcomeSeen() async {
    welcomeSeen = true;
    return const Right(unit);
  }

  @override
  FutureResult<SyncOnOpen> getSyncOnOpen() async => Right(syncOnOpen);

  @override
  FutureResult<Unit> setSyncOnOpen(SyncOnOpen choice) async {
    syncOnOpen = choice;
    return const Right(unit);
  }

  @override
  FutureResult<WidgetPrompts> getWidgetPrompts() async => Right(widgetPrompts);

  @override
  FutureResult<Unit> setWidgetPrompts(WidgetPrompts prompts) async {
    widgetPrompts = prompts;
    return const Right(unit);
  }

  @override
  FutureResult<ReminderSettings> getReminderSettings() async =>
      Right(reminders);

  @override
  FutureResult<Unit> setReminderSettings(ReminderSettings settings) async {
    reminders = settings;
    return const Right(unit);
  }
}
