# csv_healer_core

Pure Dart engine behind CSV Healer. The package has no Flutter, UI, platform-plugin, network, or `dart:io` dependency.

It provides:

- UTF-8, UTF-8 BOM, and Windows-1252 decoding;
- semicolon, comma, and tab detection;
- quote-aware CSV parsing;
- header, structure, encoding, and column-type inspection;
- protected identifier and decimal-column classification;
- selective decimal conversion and UTF-8 export.

```dart
final result = const CsvHealerEngine().analyze(bytes);
final repaired = const CsvHealerEngine().export(
  result.document,
  result.inspection,
  const CsvExportOptions(
    delimiter: CsvDelimiter.semicolon,
    includeBom: true,
    decimalSeparator: DecimalSeparator.comma,
  ),
);
```

Run the standalone suite with `dart test`. The repository's PolyForm Noncommercial License 1.0.0 applies to this package; the third-party `csv` dependency retains its own license.
