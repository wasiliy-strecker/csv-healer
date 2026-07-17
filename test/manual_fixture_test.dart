import 'dart:io';

import 'package:csv_healer_core/csv_healer_core.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const engine = CsvHealerEngine();
  const fixtureDirectory = 'test/fixtures/manual';

  test('manual fixture pack contains exactly twelve CSV files', () {
    final files = Directory(fixtureDirectory)
        .listSync()
        .whereType<File>()
        .where((file) => file.path.endsWith('.csv'))
        .toList();
    expect(files, hasLength(12));
  });

  group('manual fixtures match their documented detection', () {
    final cases = <_FixtureExpectation>[
      const _FixtureExpectation(
        name: '01_excel_de_utf8_bom.csv',
        delimiter: CsvDelimiter.semicolon,
        encoding: CsvTextEncoding.utf8Bom,
        dataRows: 3,
      ),
      const _FixtureExpectation(
        name: '02_international_comma.csv',
        delimiter: CsvDelimiter.comma,
        encoding: CsvTextEncoding.utf8,
        dataRows: 3,
      ),
      const _FixtureExpectation(
        name: '03_bank_tab.csv',
        delimiter: CsvDelimiter.tab,
        encoding: CsvTextEncoding.utf8,
        dataRows: 3,
      ),
      const _FixtureExpectation(
        name: '04_datev_windows1252.csv',
        delimiter: CsvDelimiter.semicolon,
        encoding: CsvTextEncoding.windows1252,
        dataRows: 3,
        warning: CsvWarningType.encodingFallback,
      ),
      const _FixtureExpectation(
        name: '05_shop_products.csv',
        delimiter: CsvDelimiter.semicolon,
        encoding: CsvTextEncoding.utf8,
        dataRows: 3,
      ),
      const _FixtureExpectation(
        name: '06_bank_transactions.csv',
        delimiter: CsvDelimiter.semicolon,
        encoding: CsvTextEncoding.utf8,
        dataRows: 3,
      ),
      const _FixtureExpectation(
        name: '07_quoted_special_fields.csv',
        delimiter: CsvDelimiter.semicolon,
        encoding: CsvTextEncoding.utf8,
        dataRows: 3,
      ),
      const _FixtureExpectation(
        name: '08_unclosed_quote.csv',
        delimiter: CsvDelimiter.semicolon,
        encoding: CsvTextEncoding.utf8,
        dataRows: 1,
        warning: CsvWarningType.malformedQuotes,
      ),
      const _FixtureExpectation(
        name: '09_inconsistent_columns.csv',
        delimiter: CsvDelimiter.semicolon,
        encoding: CsvTextEncoding.utf8,
        dataRows: 4,
        warning: CsvWarningType.inconsistentColumnCount,
      ),
      const _FixtureExpectation(
        name: '10_empty_duplicate_headers.csv',
        delimiter: CsvDelimiter.semicolon,
        encoding: CsvTextEncoding.utf8,
        dataRows: 2,
        warning: CsvWarningType.emptyHeader,
      ),
      const _FixtureExpectation(
        name: '11_without_header.csv',
        delimiter: CsvDelimiter.semicolon,
        encoding: CsvTextEncoding.utf8,
        dataRows: 4,
        hasHeader: false,
      ),
      const _FixtureExpectation(
        name: '12_large_650_rows.csv',
        delimiter: CsvDelimiter.semicolon,
        encoding: CsvTextEncoding.utf8,
        dataRows: 650,
      ),
    ];

    for (final fixture in cases) {
      test(fixture.name, () {
        final bytes = File(
          '$fixtureDirectory/${fixture.name}',
        ).readAsBytesSync();
        final inspection = engine.analyze(bytes).inspection;
        expect(inspection.delimiter, fixture.delimiter);
        expect(inspection.encoding, fixture.encoding);
        expect(inspection.dataRowCount, fixture.dataRows);
        expect(inspection.hasHeader, fixture.hasHeader);
        if (fixture.warning != null) {
          expect(
            inspection.warnings.map((warning) => warning.type),
            contains(fixture.warning),
          );
        }
      });
    }
  });

  test('special fixture bytes are encoded as documented', () {
    final bom = File(
      '$fixtureDirectory/01_excel_de_utf8_bom.csv',
    ).readAsBytesSync();
    expect(bom.take(3), [0xef, 0xbb, 0xbf]);

    final windows1252 = File(
      '$fixtureDirectory/04_datev_windows1252.csv',
    ).readAsBytesSync();
    expect(windows1252, contains(0xfc));
    expect(windows1252, contains(0x80));
  });
}

class _FixtureExpectation {
  const _FixtureExpectation({
    required this.name,
    required this.delimiter,
    required this.encoding,
    required this.dataRows,
    this.hasHeader = true,
    this.warning,
  });

  final String name;
  final CsvDelimiter delimiter;
  final CsvTextEncoding encoding;
  final int dataRows;
  final bool hasHeader;
  final CsvWarningType? warning;
}
