import 'dart:convert';

import 'package:csv/csv.dart';

import 'models.dart';

class CsvExporter {
  const CsvExporter();

  List<int> export(
    CsvDocument document,
    CsvInspection inspection,
    CsvExportOptions options, {
    Set<int> decimalColumns = const {},
  }) {
    final rows = <List<String>>[];
    for (var rowIndex = 0; rowIndex < document.rows.length; rowIndex++) {
      final source = document.rows[rowIndex];
      final isHeader = inspection.hasHeader && rowIndex == 0;
      final output = List<String>.from(source);
      if (!isHeader) {
        for (final columnIndex in decimalColumns) {
          if (columnIndex >= output.length ||
              columnIndex >= inspection.columns.length) {
            continue;
          }
          final profile = inspection.columns[columnIndex];
          if (!profile.isNumericCandidate || profile.isProtected) continue;
          output[columnIndex] = convertDecimalValue(
            output[columnIndex],
            profile.detectedDecimalSeparator,
            options.decimalSeparator,
          );
        }
      }
      rows.add(output);
    }
    final encoded = Csv(
      fieldDelimiter: options.delimiter.character,
      lineDelimiter: '\r\n',
      addBom: options.includeBom,
      autoDetect: false,
    ).encode(rows);
    return utf8.encode(encoded);
  }

  String convertDecimalValue(
    String value,
    DecimalSeparator? source,
    DecimalSeparator target,
  ) {
    if (source == null || source == target) return value;
    final trimmed = value.trim();
    if (!RegExp(r'^[+-]?\d+(?:[.,]\d+)?$').hasMatch(trimmed)) return value;
    return value.replaceFirst(source.character, target.character);
  }
}
