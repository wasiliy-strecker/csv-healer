// ignore_for_file: avoid_print

import 'dart:convert';

import 'package:csv_healer_core/csv_healer_core.dart';

void main() {
  const rowCount = 100000;
  final source = StringBuffer('Kunde;Bestellnummer;Betrag;Datum\n');
  for (var index = 0; index < rowCount; index++) {
    source.writeln(
      'Kunde $index;ORD-${index.toString().padLeft(7, '0')};'
      '${index % 10000},${index % 100};16.07.2026',
    );
  }

  const engine = CsvHealerEngine();
  final analysisWatch = Stopwatch()..start();
  final result = engine.analyze(utf8.encode(source.toString()));
  analysisWatch.stop();

  final exportWatch = Stopwatch()..start();
  final output = engine.export(
    result.document,
    result.inspection,
    const CsvExportOptions(
      delimiter: CsvDelimiter.comma,
      includeBom: false,
      decimalSeparator: DecimalSeparator.point,
    ),
    decimalColumns: const {2},
  );
  exportWatch.stop();

  if (result.inspection.dataRowCount != rowCount || output.isEmpty) {
    throw StateError('Benchmark validation failed.');
  }

  // Benchmark output intentionally contains metrics only, never CSV content.
  print('Rows: $rowCount');
  print('Analyze: ${analysisWatch.elapsedMilliseconds} ms');
  print('Export: ${exportWatch.elapsedMilliseconds} ms');
  print('Output: ${output.length} bytes');
}
