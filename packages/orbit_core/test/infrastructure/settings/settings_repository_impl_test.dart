import 'package:orbit_core/src/domain/people/people_sort.dart';
import 'package:orbit_core/src/domain/reminders/reminder_settings.dart';
import 'package:orbit_core/src/domain/reminders/reminder_time.dart';
import 'package:orbit_core/src/domain/settings/appearance.dart';
import 'package:orbit_core/src/domain/settings/sync_on_open.dart';
import 'package:orbit_core/src/domain/settings/widget_prompts.dart';
import 'package:orbit_core/src/infrastructure/database/orbit_database.dart';
import 'package:orbit_core/src/infrastructure/settings/settings_repository_impl.dart';
import 'package:orbit_core/src/infrastructure/settings/settings_store.dart';
import 'package:test/test.dart';

void main() {
  late OrbitDatabase db;
  late SettingsStore store;
  late SettingsRepositoryImpl repository;

  setUp(() {
    db = OrbitDatabase.inMemory();
    store = SettingsStore(db);
    repository = SettingsRepositoryImpl(store);
  });
  tearDown(() => db.close());

  test('theme defaults to system', () async {
    final theme = await repository.getThemePreference();
    expect(theme.getRight().toNullable(), ThemePreference.system);
  });

  test('a saved theme is read back', () async {
    await repository.setThemePreference(ThemePreference.dark);
    final theme = await repository.getThemePreference();
    expect(theme.getRight().toNullable(), ThemePreference.dark);
  });

  test('an unknown stored value falls back to system', () async {
    await store.write(SettingKeys.themePreference, 'sepia');
    final theme = await repository.getThemePreference();
    expect(theme.getRight().toNullable(), ThemePreference.system);
  });

  test('people order defaults to name and is saved', () async {
    expect(
      (await repository.getPeopleSort()).getRight().toNullable(),
      PeopleSort.name,
    );
    await repository.setPeopleSort(PeopleSort.lastContact);
    expect(
      (await repository.getPeopleSort()).getRight().toNullable(),
      PeopleSort.lastContact,
    );
  });

  test('the map legend is open until closed, and can open again', () async {
    Future<bool?> open() async =>
        (await repository.getMapLegendOpen()).getRight().toNullable();
    expect(await open(), isTrue);
    await repository.setMapLegendOpen(open: false);
    expect(await open(), isFalse);
    await repository.setMapLegendOpen(open: true);
    expect(await open(), isTrue);
  });

  test('the welcome is unseen until noted', () async {
    expect((await repository.getWelcomeSeen()).getRight().toNullable(), false);
    await repository.setWelcomeSeen();
    expect((await repository.getWelcomeSeen()).getRight().toNullable(), true);
  });

  test('syncing on open asks until chosen otherwise', () async {
    expect(
      (await repository.getSyncOnOpen()).getRight().toNullable(),
      SyncOnOpen.ask,
    );
    await repository.setSyncOnOpen(SyncOnOpen.automatically);
    expect(
      (await repository.getSyncOnOpen()).getRight().toNullable(),
      SyncOnOpen.automatically,
    );
  });

  test('widget prompts are kept and can be taken back', () async {
    expect(
      (await repository.getWidgetPrompts()).getRight().toNullable(),
      const WidgetPrompts(),
    );
    final prompts = WidgetPrompts(
      suggested: true,
      autostartQuietUntil: DateTime.utc(2026, 12, 24, 9),
      autostartConfirmed: true,
    );
    await repository.setWidgetPrompts(prompts);
    expect(
      (await repository.getWidgetPrompts()).getRight().toNullable(),
      prompts,
    );
    await repository.setWidgetPrompts(const WidgetPrompts());
    expect(
      (await repository.getWidgetPrompts()).getRight().toNullable(),
      const WidgetPrompts(),
    );
  });

  test('watch emits changes', () async {
    final emitted = repository.watchThemePreference().take(2).toList();
    await Future<void>.delayed(Duration.zero);
    await repository.setThemePreference(ThemePreference.light);
    expect(await emitted, [ThemePreference.system, ThemePreference.light]);
  });

  group('reminders', () {
    test('are all off at first', () async {
      final saved = await repository.getReminderSettings();
      expect(saved.getRight().toNullable(), const ReminderSettings());
    });

    test('are read back as saved', () async {
      const settings = ReminderSettings(
        dailyOn: true,
        dailyTimes: [ReminderTime.hm(7, 30)],
        checkInsOn: true,
        checkInsPerDay: 3,
        windowStart: ReminderTime.hm(11, 0),
        windowEnd: ReminderTime.hm(19, 15),
        followUpOn: true,
        suggested: true,
      );
      await repository.setReminderSettings(settings);

      final saved = await repository.getReminderSettings();
      expect(saved.getRight().toNullable(), settings);
    });

    test('broken values fall back to the defaults', () async {
      await store.write(
        SettingKeys.reminders,
        '{"dailyOn": "yes", "dailyTimes": [540, 99999], '
        '"checkInsPerDay": 9, "followUpOn": true}',
      );

      final saved = (await repository.getReminderSettings())
          .getRight()
          .toNullable();
      expect(
        saved,
        const ReminderSettings(
          dailyTimes: [ReminderTime.hm(9, 0)],
          followUpOn: true,
        ),
      );
    });
  });
}
