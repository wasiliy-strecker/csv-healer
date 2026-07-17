# Repository Guidelines

## Project Structure

Runtime Flutter code lives in `lib/`: app bootstrap, routing, and theme in `lib/app/`; workflows in `lib/features/`; local platform adapters and reusable widgets in `lib/shared/`. CSV parsing and transformation live in `packages/csv_healer_core/`, a pure Dart package without Flutter or `dart:io`. Flutter tests belong in `test/`; core tests and fixtures stay with the core package. Architecture and audit notes belong in `docs/`.

## Architecture Rules

Use Riverpod controllers with immutable state and explicit gateway interfaces. Keep parsing, delimiter/encoding detection, validation, decimal conversion, and export independent of Flutter. CSV bytes, paths, previews, and profiles must never leave the device: do not add uploads, analytics, telemetry, or remote APIs. Preserve macOS and Windows support and keep UI/file abstractions adaptable to future iOS and Android targets. Never overwrite an original without explicit confirmation.

## Commands

- `flutter pub get`: resolve Flutter and local package dependencies.
- `dart format .`: format all Dart source and tests.
- `flutter analyze`: run static analysis.
- `flutter test`: run Flutter unit and widget tests.
- `cd packages/csv_healer_core && dart test`: verify the pure Dart engine.
- `flutter run -d macos`: run locally on macOS.
- `flutter build macos`: build the macOS application.
- `flutter build windows`: verify on a Windows host.

## Style and Tests

Follow `flutter_lints`, two-space indentation, `PascalCase` types, `camelCase` members, and `snake_case.dart` filenames. Keep widgets and controllers focused. Name tests `*_test.dart` and use only synthetic fixtures. Every behavior change needs an automated test or documented manual verification.

## Definition of Done

Format, analyze, run both test suites, and build affected desktop targets. Confirm local-only data flow, overwrite protection, responsive UI, safe batch failure isolation, and unchanged reference repositories. Add a dated entry under `CODEX/changelog/YYYY/MM/DD/`. Do not initialize Git, commit, or push until the user supplies the repository link and explicitly requests Git work.
