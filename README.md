# Orbit

[![CI](https://github.com/arturnkrsargsyan/Orbit/actions/workflows/ci.yml/badge.svg)](https://github.com/arturnkrsargsyan/Orbit/actions/workflows/ci.yml)

A private journal for your mood and your relationships. Log how you feel and how your time with people goes; over time Orbit shows the patterns: who lifts you, who drains you, who you haven't spoken to in a while, and which mistakes you keep repeating.

Local-first: no accounts, no cloud, no analytics. Your data stays on your devices.

Flutter app for **Android, iOS and Windows**.

## What it does

- **Today:** log your mood (1–10, with feeling tags and a note) as often as you like, and see the day at a glance.
- **People:** a profile for each person: role, traits, habits, closeness and how close you'd like to be, birthday, the day you met, how they relate to others ("Anna is Ben's teacher").
- **Interactions:** log time spent with one or more people, how it went, and what you would do differently next time.
- **Plans:** things you mean to do with someone, shown under "Coming up".
- **Insights:** how your mood changes around each person, who you're drifting away from, mistakes you repeat, and a weekly summary. Every insight says how many records stand behind it, and it shows patterns, never causes.
- **Map:** the people around you as a sky, with you in the centre and groups drawn from their relations.
- **Backup:** one `.orbit` file, protected with a password by default; importing merges into what's already there.
- **Sync:** a phone and a Windows PC sync with each other over your own Wi-Fi, after pairing with a QR code.
- **Home-screen widget:** log your mood in one tap without opening the app (Android; iOS 17+).
- **Windows:** the same app with a wider layout, a navigation rail and keyboard shortcuts.

All ratings use one scale: 1 is worst, 10 is best.

## Architecture

```mermaid
flowchart TB
  subgraph app["app/ (Flutter)"]
    direction TB
    P["presentation<br/>screens, widgets, router, theme"]
    A["application<br/>cubits: Watcher, Performer, Holder, Fetcher"]
    DI["di<br/>injectable + get_it"]
    PL["platform code<br/>widget (Kotlin / Swift), sync transport, file sharing"]
  end
  subgraph core["packages/orbit_core/ (pure Dart)"]
    direction TB
    D["domain<br/>entities, value objects, repository interfaces, Failure, Clock"]
    I["infrastructure<br/>Drift database, repositories, insights, merge, backup, sync"]
  end
  DB[("SQLite")]
  W["Home-screen widget"]
  PC["Other device<br/>(phone ↔ PC)"]

  P --> A
  A --> D
  I --> D
  I --> DB
  DI -.-> A
  DI -.-> I
  W -- "tap → background Dart" --> PL
  PL --> A
  PL <-- "WebSocket over TLS, local Wi-Fi" --> PC
```

- **Two packages in one pub workspace.** `orbit_core` holds every rule and all data access in pure Dart, so it is tested without Flutter and shared by all three platforms. `app` holds the screens, cubits and platform code.
- **Strict layers.** The domain imports nothing from outer layers. Cubits depend only on the domain (repository interfaces), never on infrastructure or presentation. Repositories return `Result<T>` (`Either<Failure, T>` from fpdart) instead of throwing.
- **Streams first.** Drift watch queries become repository streams, which Watcher cubits listen to. Saving a mood updates Today, People, Insights and the widget by itself.
- **Everything injected.** The database, clock, device ID and ID generator come through DI, so tests use an in-memory database and a fake clock.
- **IDs and time.** Records use UUID v7 IDs. Every moment is stored as UTC plus the offset it was logged at, so an entry stays on the day you lived it after you change time zone.

```
app/                    Flutter app (presentation + application layers, DI, routing, theme)
  lib/presentation/     one folder per screen
  lib/application/      one folder per cubit
  android/, ios/        native widget code (Glance, WidgetKit)
packages/orbit_core/    Pure Dart: domain and infrastructure layers
```

## Main technical decisions

- **One Flutter app for every platform.** The original plan had a separate Windows app; Flutter already targets Windows, so it's one app with adaptive layouts plus a shared core package.
- **No database encryption.** Plain SQLite through Drift. Android and iOS already encrypt app storage and sandbox it; on Windows the key would sit where any process of the same user could read it. SQLCipher would have made the Windows build, the widget, backup and sync much harder for little real gain. Data access stays behind repositories, so encryption could be added later without touching screens.
- **Newest edit wins, per record.** Conflicts between devices are settled by a hybrid logical clock (time plus a counter, device ID as the tie-breaker), so disagreeing device clocks can't scramble the order. Deletes travel as tombstones.
- **One merge for backup and sync.** Importing a backup and syncing use the same merger, so importing twice does no harm and an empty app gets a full restore.
- **Sync sends only what's new.** Each row has a local change counter, and each peer remembers how far it has received. Everything received is applied in one transaction, so an interrupted sync applies nothing and simply runs again. Devices refuse to sync with a different schema version or clocks more than an hour apart.
- **Sync over TLS with a pinned certificate.** The PC listens while Orbit is open; the phone connects. The PC makes its own certificate, and the pairing QR carries its fingerprint, so the phone trusts only that PC. A one-time secret in the QR becomes a long-lived token. Discovery uses mDNS on the local network.
- **The widget saves through Dart.** The widget UI is native (Jetpack Glance on Android, WidgetKit on iOS), but a tap wakes a background Dart process that saves through the normal repository. Writing SQLite from Kotlin or Swift would duplicate the schema rules in two more languages. The widget's colours are generated from the app's palette by a test that fails if they drift.
- **Insights are plain rules, not AI.** Mood before and after an interaction is compared within a 6-hour window; an insight stays hidden until it has enough records, and the weekly summary is built from fixed sentence templates.
- **Testing scope.** Unit, cubit and widget tests run on every push in CI; no golden or integration tests.

## Privacy

- **No accounts, no analytics, no crash reporting, no ads.** Orbit needs no internet connection.
- **Your data lives in one SQLite database on your device.** It is protected by the operating system's storage encryption and app sandboxing, not by its own encryption (see above). There is no separate app lock: anyone using your unlocked device can open Orbit.
- **The only network use is sync between your own devices** on your Wi-Fi, encrypted with TLS. Nothing is sent anywhere else.
- **Android's automatic backup to Google Drive is turned off**, so the database never leaves the phone that way.
- **Backups are yours to keep.** An exported `.orbit` file is encrypted with AES-GCM by default, using a key derived from your password with Argon2id. The password is stored nowhere, so a forgotten password means a lost backup.
- **Sync keys and tokens** stay in the local database. They are never exported, synced or put in a backup.
- **Permissions:**
  - Camera: only to scan the pairing QR code.
  - Local network (internet, network state, Wi-Fi multicast on Android; local network on iOS): only to find your PC and sync with it.
  - On Windows, the firewall asks once whether Orbit may listen on your network; this is needed for your phone to connect.

## Getting started

Requires Flutter 3.50 or newer. A Dart pub workspace: one `pub get` at the root resolves both packages.

```sh
flutter pub get

# Generate code (also needed after every pull; generated files are not committed)
cd packages/orbit_core && dart run build_runner build && cd ../..
cd app && dart run build_runner build

cd app && flutter run
```

Debug builds can fill the app with sample data from Settings, to try Insights and the Map without logging for weeks.

### Platforms

- **Android:** `flutter build apk --release`. The widget's tap handler is kept in release builds by `android/app/proguard-rules.pro`. On some phones (Xiaomi and others) the widget needs Autostart allowed; Orbit explains how in Settings.
- **Windows:** needs Visual Studio with the "Desktop development with C++" workload. `flutter build windows --release`, then run `build/windows/x64/runner/Release/orbit.exe`.
- **iOS:** needs a Mac with Xcode. The app runs on iOS 15+; the widget needs iOS 17+ and an App Group (`group.com.orbitjournal.app`), which needs a paid Apple developer account. The widget's Swift code is in `app/ios/MoodWidget/`; its Xcode target is created once on a Mac, as described in the next section.

### iOS widget: one-time Xcode setup

Only needed until the widget's Xcode target is committed. From `app/ios`:

1. `mv MoodWidget MoodWidget.orbit` (Xcode wants to create the folder itself).
2. `open Runner.xcworkspace` → File → New → Target → iOS → **Widget Extension**. Product Name **MoodWidget**; untick Live Activity, Control and Configuration App Intent. Finish, and answer **Cancel** to "Activate scheme?".
3. `rm MoodWidget/*.swift && mv MoodWidget.orbit/*.swift MoodWidget/ && rmdir MoodWidget.orbit`
4. Select `MoodWidget/LogMoodIntent.swift` and, under Target Membership, tick **Runner** too.
5. MoodWidget target → General → Minimum Deployments: **iOS 17.0**.
6. On both the Runner and MoodWidget targets: Signing & Capabilities → choose your team → + Capability → **App Groups** → `group.com.orbitjournal.app`.
7. Runner target → Build Phases: drag **Embed Foundation Extensions** above **Run Script**.
8. From `app`: `flutter run --release` on an iPhone with iOS 17 or newer.

## Tests

```sh
cd packages/orbit_core && dart test
cd app && flutter test
```

CI (GitHub Actions) generates the code, runs `flutter analyze` and both test suites on every push.

The widget palettes in Kotlin and Swift are generated copies of the app's colours. After changing the mood colours, regenerate them with:

```sh
cd app && UPDATE_WIDGET_PALETTE=1 flutter test test/presentation/mood_widget
```
