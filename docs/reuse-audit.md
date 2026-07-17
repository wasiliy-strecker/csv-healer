# Reuse Audit

Geprüfte Referenzen: `ai_contract_manager` und `ai_warranty_manager`. Untersucht wurden jeweils `lib/`, `test/`, `pubspec.yaml`, `analysis_options.yaml`, `AGENTS.md` und lokale Dart-Pakete. Secrets, Signing-Dateien und Produktkonfigurationen waren ausdrücklich ausgeschlossen.

## Übernommene oder angepasst nachgebaute Muster

| Kandidat | Ursprung | Dependencies | Desktop | Entscheidung |
| --- | --- | --- | --- | --- |
| Material-3-Theme | `ai_contract_manager/lib/app/theme/app_theme.dart` und entsprechender Warranty-Pfad | Flutter | Ja | Konzept angepasst neu erstellt. Eigene Farben, Formen und Produktidentität für CSV Healer. |
| Riverpod-Bootstrap | `ai_contract_manager/lib/main.dart` | `flutter_riverpod` | Ja | Kleines `ProviderScope`-Muster übernommen. Keine App-spezifische Logik kopiert. |
| Immutable Controller-States | `ai_contract_manager/lib/features/scan/application/scan_flow_view_model.dart` | Riverpod | Ja | Vereinfacht als synchroner `Notifier` mit asynchronen Aktionen nachgebaut. |
| Provider-Overrides in Tests | `ai_contract_manager/test/widget_test.dart` und Warranty-Entsprechung | `flutter_test`, Riverpod | Ja | Für austauschbare Datei-Gateways angepasst. |
| Lint-Konfiguration | beide `analysis_options.yaml` | `flutter_lints` | Ja | Unverändert als Flutter-Standard eingesetzt; Gateway-Ausnahme entfällt. |

## Nicht verwendet

- `go_router` aus den Referenz-Apps wurde nicht kopiert. Für die inzwischen
  mehrteilige Produktnavigation wird eine kleine eigene Shell auf Basis des
  offiziellen Pakets verwendet.
- `file_picker`-Dialoge aus `features/backup/.../backup_screen.dart`: stark mit Backup-UI gekoppelt. Stattdessen wurde eine testbare Gateway-Abstraktion mit dem desktop- und mobilefähigen `file_selector` neu erstellt.
- OCR-, AI-, Vault-, Reminder-, Subscription- und Analytics-Module: produktspezifisch und für lokale CSV-Verarbeitung nicht relevant.
- Schriftarten, Icons, Bundle-IDs, App-Namen und Businesslogik: aus Sicherheits- und Identitätsgründen nicht übernommen.
- Lokale Gateway-Pakete: backendbezogen und nicht generisch für CSV-Verarbeitung.

Es wurden keine Tabellen-, CSV-, Logging- oder Lokalisierungsbausteine gefunden, die klein genug und zugleich für macOS sowie Windows passend waren. `csv_healer_core` bleibt als lokales reines Dart-Package sauber getrennt, ohne Kopplung an andere Repositories.
