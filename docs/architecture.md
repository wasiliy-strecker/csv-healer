# Product Architecture

CSV Healer is one fully featured source-available product. The repository does not contain Free/Pro feature flags, remote entitlements, telemetry, or license-server code. Commercial distribution can be added later without coupling CSV processing to licensing infrastructure.

## Boundaries

- `lib/app/` owns routing, navigation, theme, and bootstrap.
- `lib/features/healer/` owns the single-file workflow.
- `lib/features/batch/` owns batch orchestration and progress.
- `lib/features/profiles/` owns repair-profile editing and persistence.
- `lib/shared/` contains local file adapters and reusable presentation components.
- `packages/csv_healer_core/` remains pure Dart and owns parsing, inspection, validation, transformation, and export.

CSV bytes flow only from user-selected local sources through local gateways into the core engine and back to a user-selected output. UI and persistence layers never send file content, preview data, file paths, or profile data to a network service.

## Platform strategy

macOS and Windows are primary. File selection and profile storage use Flutter-supported abstractions that also cover Android and iOS. Desktop drag-and-drop is isolated behind a gateway and remains an optional enhancement rather than a domain dependency.
