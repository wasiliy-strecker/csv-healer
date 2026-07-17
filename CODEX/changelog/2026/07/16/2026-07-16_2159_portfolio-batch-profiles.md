# Source-Available Portfolio-Ausbau

- Ein-Produkt-Architektur eingeführt und die Flutter-Schicht aus dem alten App-Package zurück nach `lib/` geführt; reine Dart-CSV-Engine bleibt separat.
- MIT/Open-Core-Modell durch PolyForm Noncommercial 1.0.0, Recruiting-Evaluation, kommerzielle Hinweise und Third-Party-Notices ersetzt.
- Adaptive Navigation für Einzeldatei, Stapel, Profile, Einstellungen und Produktinformationen ergänzt.
- Lokale, versionierte Reparaturprofile mit atomarer Speicherung, Recovery und beschädigtem JSON-Backup umgesetzt.
- Sichere Stapelverarbeitung mit Zwei-Dateien-Limit, Abbruch, Fehlerisolation, strukturellem Prüfstatus und exklusiv kollisionsfreien Exporten ergänzt.
- Einzeldatei-Oberfläche in Workspace-, Vorschau-, Export- und gemeinsame Komponenten geteilt.
- Portfolio-README, Architekturdiagramm, Benchmark, macOS-/Windows-CI und Tests für Batch, Profile und responsive Navigation ergänzt.

## Verifikation

- `flutter analyze`
- `flutter test`
- `cd packages/csv_healer_core && dart test`
- `dart run benchmark/csv_engine_benchmark.dart`
- `flutter build macos`
