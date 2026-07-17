import 'dart:convert';

import 'package:csv_healer_core/csv_healer_core.dart';
import 'package:test/test.dart';

void main() {
  const engine = CsvHealerEngine();

  group('delimiter detection', () {
    test('detects semicolons', () {
      final result = engine.analyze(utf8.encode('Name;Betrag\nAnna;1,23'));
      expect(result.inspection.delimiter, CsvDelimiter.semicolon);
    });

    test('detects commas', () {
      final result = engine.analyze(utf8.encode('Name,Amount\nAnna,1.23'));
      expect(result.inspection.delimiter, CsvDelimiter.comma);
    });

    test('detects tabs', () {
      final result = engine.analyze(utf8.encode('Name\tAmount\nAnna\t1.23'));
      expect(result.inspection.delimiter, CsvDelimiter.tab);
    });
  });

  group('encoding detection', () {
    test('detects and removes UTF-8 BOM', () {
      final result = engine.analyze([
        0xef,
        0xbb,
        0xbf,
        ...utf8.encode('Name;Ort\n1;München'),
      ]);
      expect(result.inspection.encoding, CsvTextEncoding.utf8Bom);
      expect(result.document.rows.first.first, 'Name');
    });

    test('falls back to Windows-1252 and preserves German umlauts', () {
      final result = engine.analyze(latin1.encode('Name;Ort\n1;München'));
      expect(result.inspection.encoding, CsvTextEncoding.windows1252);
      expect(result.document.rows[1][1], 'München');
      expect(
        result.inspection.warnings.map((warning) => warning.type),
        contains(CsvWarningType.encodingFallback),
      );
    });
  });

  group('CSV parsing and validation', () {
    test('keeps delimiters inside quoted fields', () {
      final result = engine.analyze(
        utf8.encode('Name;Notiz\nAnna;"rot; grün"'),
      );
      expect(result.document.rows[1], ['Anna', 'rot; grün']);
    });

    test('keeps line breaks inside quoted fields', () {
      final result = engine.analyze(
        utf8.encode('Name;Notiz\nAnna;"Zeile 1\nZeile 2"'),
      );
      expect(result.document.rows, hasLength(2));
      expect(result.document.rows[1][1], 'Zeile 1\nZeile 2');
    });

    test('unescapes doubled quotes inside quoted fields', () {
      final result = engine.analyze(
        utf8.encode('Name;Notiz\nAnna;"Sie sagt ""Hallo"""'),
      );
      expect(result.document.rows[1][1], 'Sie sagt "Hallo"');
    });

    test('reports inconsistent column counts', () {
      final result = engine.analyze(
        utf8.encode('Name;Betrag\nAnna;1,20\nBob\nCara;2,50;extra'),
      );
      final warning = result.inspection.warnings.singleWhere(
        (item) => item.type == CsvWarningType.inconsistentColumnCount,
      );
      expect(warning.rowIndexes, [3, 4]);
    });

    test('reports empty and duplicate headers', () {
      final result = engine.analyze(
        utf8.encode('Name;;Name\nAnna;x;y'),
        hasHeaderOverride: true,
      );
      final types = result.inspection.warnings.map((warning) => warning.type);
      expect(types, contains(CsvWarningType.emptyHeader));
      expect(types, contains(CsvWarningType.duplicateHeader));
    });
  });

  group('column type detection', () {
    test('classifies common CSV column types', () {
      final result = engine.analyze(
        utf8.encode(
          'Kunde;Rechnungsnummer;Betrag;Datum;IBAN;Menge;Leer;Gemischt\n'
          'Anna;RE-1001;12,50;14.07.2026;DE89370400440532013000;2;;Text\n'
          'Bob;RE-1002;9,99;15.07.2026;DE89370400440532013000;3;;42\n'
          'Cara;RE-1003;-1,20;16.07.2026;DE89370400440532013000;4;;2026-07-16\n'
          'Dora;RE-1004;3,40;17.07.2026;DE89370400440532013000;5;;4.5\n'
          'Emil;RE-1005;N/A;18.07.2026;DE89370400440532013000;6;;Notiz',
        ),
        hasHeaderOverride: true,
      );

      expect(result.inspection.columns.map((column) => column.detectedType), [
        CsvColumnType.text,
        CsvColumnType.identifier,
        CsvColumnType.decimal,
        CsvColumnType.date,
        CsvColumnType.iban,
        CsvColumnType.integer,
        CsvColumnType.empty,
        CsvColumnType.mixed,
      ]);
      expect(
        result.inspection.columns[2].detectedDecimalSeparator,
        DecimalSeparator.comma,
      );
      expect(result.inspection.columns[2].isNumericCandidate, isTrue);
      expect(result.inspection.columns[1].isProtected, isTrue);
      expect(result.inspection.columns[3].isProtected, isTrue);
      expect(result.inspection.columns[4].isProtected, isTrue);
    });

    test(
      'treats leading-zero values and identifier headers as identifiers',
      () {
        final result = engine.analyze(
          utf8.encode('Code;PLZ\n0012;01234\n0013;04567\n0014;00001'),
          hasHeaderOverride: true,
        );

        expect(
          result.inspection.columns[0].detectedType,
          CsvColumnType.identifier,
        );
        expect(result.inspection.columns[0].protectionReason, 'Führende Null');
        expect(
          result.inspection.columns[1].detectedType,
          CsvColumnType.identifier,
        );
        expect(result.inspection.columns[1].protectionReason, 'Kennung');
      },
    );
  });

  group('decimal conversion', () {
    test(
      'converts decimal comma to decimal point only in selected columns',
      () {
        final result = engine.analyze(
          utf8.encode(
            'Name;Betrag;ID;PLZ;Datum;IBAN\n'
            'Anna;1,23;100.25;01234;01.02.2026;DE89370400440532013000',
          ),
        );
        final bytes = engine.export(
          result.document,
          result.inspection,
          const CsvExportOptions(
            delimiter: CsvDelimiter.semicolon,
            includeBom: false,
            decimalSeparator: DecimalSeparator.point,
          ),
          decimalColumns: {1, 2, 3, 4, 5},
        );
        final text = utf8.decode(bytes);
        expect(
          text,
          contains('Anna;1.23;100.25;01234;01.02.2026;DE89370400440532013000'),
        );
      },
    );

    test('converts decimal point to comma', () {
      final result = engine.analyze(
        utf8.encode('Name,Amount,Article\nAnna,1.23,9.99'),
      );
      final text = utf8.decode(
        engine.export(
          result.document,
          result.inspection,
          const CsvExportOptions(
            delimiter: CsvDelimiter.semicolon,
            includeBom: false,
            decimalSeparator: DecimalSeparator.comma,
          ),
          decimalColumns: {1, 2},
        ),
      );
      expect(text, contains('Anna;1,23;9.99'));
    });

    test('leaves nonnumeric values unchanged in numeric columns', () {
      final result = engine.analyze(
        utf8.encode('Name;Betrag\nA;1,10\nB;2,20\nC;N/A\nD;3,30\nE;4,40'),
      );
      final text = utf8.decode(
        engine.export(
          result.document,
          result.inspection,
          const CsvExportOptions(
            delimiter: CsvDelimiter.semicolon,
            includeBom: false,
            decimalSeparator: DecimalSeparator.point,
          ),
          decimalColumns: {1},
        ),
      );
      expect(text, contains('C;N/A'));
      expect(text, contains('A;1.10'));
    });
  });

  group('export encoding', () {
    test('adds UTF-8 BOM when requested', () {
      final result = engine.analyze(utf8.encode('Name;Wert\nA;1'));
      final bytes = engine.export(
        result.document,
        result.inspection,
        const CsvExportOptions(
          delimiter: CsvDelimiter.semicolon,
          includeBom: true,
          decimalSeparator: DecimalSeparator.comma,
        ),
      );
      expect(bytes.take(3), [0xef, 0xbb, 0xbf]);
    });

    test('omits UTF-8 BOM when not requested', () {
      final result = engine.analyze(utf8.encode('Name;Wert\nA;1'));
      final bytes = engine.export(
        result.document,
        result.inspection,
        const CsvExportOptions(
          delimiter: CsvDelimiter.comma,
          includeBom: false,
          decimalSeparator: DecimalSeparator.point,
        ),
      );
      expect(bytes.take(3), isNot([0xef, 0xbb, 0xbf]));
      expect(utf8.decode(bytes), contains('Name,Wert'));
    });
  });
}
