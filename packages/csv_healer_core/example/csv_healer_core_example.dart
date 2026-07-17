import 'dart:convert';

import 'package:csv_healer_core/csv_healer_core.dart';

void main() {
  final result = const CsvHealerEngine().analyze(
    utf8.encode('Name;Betrag\nBeispiel;12,50'),
  );
  print('${result.inspection.dataRowCount} Datenzeile erkannt.');
}
