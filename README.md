# CSV Healer

**Repariert CSV-Dateien für Excel, DATEV, Shops und Banken.**

CSV Healer is a desktop-first Flutter application for inspecting, repairing, and safely exporting real-world CSV files. It combines a responsive Material 3 interface with a Flutter-independent Dart engine. Every byte stays on the user's device: no uploads, telemetry, analytics, accounts, or remote APIs.

> Current targets: macOS and Windows · UI: German · Architecture ready for future iOS and Android adapters

## Product highlights

- Native single- and multi-file selection plus desktop drag-and-drop
- Automatic semicolon, comma, tab, UTF-8/BOM, and Windows-1252 detection
- Quote-aware parsing including embedded delimiters and line breaks
- Virtualized preview of up to 500 rows with inferred column types
- Explainable warnings for structural, encoding, and header problems
- Safe decimal conversion that protects IDs, SKUs, postal codes, dates, and IBANs
- Excel Germany, International, and editable local repair profiles
- Batch queue with two-file concurrency, cancellation, progress, and failure isolation
- Collision-safe output names; originals are never silently overwritten

## Preview downloads

Source code and native evaluation builds are published on the [GitHub Releases page](https://github.com/wasiliy-strecker/csv-healer/releases). The current `v0.1.0` preview provides a universal macOS app and a Windows x64 build.

> Preview binaries are not yet signed or notarized. macOS Gatekeeper or Windows SmartScreen may therefore require explicit approval before starting the application. Review the source and checksums before running a downloaded build. Production signing and platform installers are planned for a later release.

## Architecture

```mermaid
flowchart LR
    UI[Adaptive Flutter UI] --> C[Riverpod controllers]
    C --> G[Local file/profile gateways]
    C --> CORE[Pure Dart csv_healer_core]
    CORE --> A[Detect & analyze]
    CORE --> V[Validate & protect]
    CORE --> E[Transform & export]
    G --> DISK[(Local device only)]
```

`lib/app/` owns routing, theme, and adaptive navigation. Feature modules under `lib/features/` contain single-file healing, batch processing, and saved profiles. `packages/csv_healer_core/` has no Flutter dependency and owns all CSV parsing, inspection, transformation, and export rules. Platform access stays behind replaceable gateways.

Detailed decisions are documented in [Product Architecture](docs/architecture.md) and [Reuse Audit](docs/reuse-audit.md).

## Run locally

Flutter stable 3.44.6 or newer is recommended.

```sh
flutter pub get
flutter run -d macos
```

On Windows use `flutter run -d windows`. The anonymized manual test pack under `test/fixtures/manual/` covers Excel, DATEV, shop, banking, encoding, quote, header, and large-file scenarios.

## Quality checks

```sh
dart format --output=none --set-exit-if-changed .
flutter analyze
flutter test
(cd packages/csv_healer_core && dart test)
flutter build macos
# On a Windows host:
flutter build windows
```

Run the synthetic engine benchmark with `dart run benchmark/csv_engine_benchmark.dart`. GitHub Actions runs formatting, analysis, both test suites, and native builds on macOS and Windows.

## Privacy and security

CSV content, filenames, file paths, previews, warnings, and repair profiles never leave the device. Profiles are stored as versioned JSON in the platform application-support directory. Writes use a recoverable replacement strategy; malformed profile storage is backed up before defaults are restored.

Security reports must use synthetic data. See [SECURITY.md](SECURITY.md).

## License

This project is source-available under the [PolyForm Noncommercial License 1.0.0](LICENSE). Personal and other noncommercial use is permitted. Commercial use requires a separate written license described in [COMMERCIAL-LICENSE.md](COMMERCIAL-LICENSE.md).

Technical evaluation for recruitment purposes is permitted under [EVALUATION-GRANT.md](EVALUATION-GRANT.md).

**This project is source-available, not open source.** Third-party components retain their own licenses; see [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
