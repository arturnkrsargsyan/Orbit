# Orbit

[![CI](https://github.com/arturnkrsargsyan/Orbit/actions/workflows/ci.yml/badge.svg)](https://github.com/arturnkrsargsyan/Orbit/actions/workflows/ci.yml)

A private journal for your mood and your relationships. Log how you feel and how your time with people goes; over time Orbit shows the patterns: who lifts you, who drains you, who you haven't spoken to in a while, and which mistakes you keep repeating.

Local-first: no accounts, no cloud, no analytics. Your data stays on your devices.

Flutter app for **Android, iOS and Windows**.

> Work in progress, built stage by stage. The full README (architecture diagram, decision notes, performance numbers) comes at the end.

## Repository layout

```
app/                    Flutter app (presentation + application layers, DI, routing, theme)
packages/orbit_core/    Pure Dart: domain and infrastructure layers, shared by every platform
```

A Dart pub workspace: one `pub get` at the root resolves both.

## Getting started

Requires Flutter 3.50 or newer.

```sh
flutter pub get

# Generate code (also needed after every pull; generated files are not committed)
cd packages/orbit_core && dart run build_runner build --delete-conflicting-outputs && cd ../..
cd app && dart run build_runner build --delete-conflicting-outputs

flutter run
```

## Tests

```sh
cd packages/orbit_core && dart test
cd app && flutter test
```
