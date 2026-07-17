import 'dart:convert';
import 'dart:io';

const _outputDirectory = 'test/fixtures/manual';

void main() {
  final directory = Directory(_outputDirectory)..createSync(recursive: true);

  _writeUtf8(
    directory,
    '01_excel_de_utf8_bom.csv',
    _lines([
      'Kunde;Rechnungsnummer;Betrag;Datum',
      'Musterhandel Nord;RE-1001;1234,50;14.07.2026',
      'Beispiel & Partner;RE-1002;89,90;15.07.2026',
      'Testwerk Süd;RE-1003;-12,40;16.07.2026',
    ]),
    includeBom: true,
  );

  _writeUtf8(
    directory,
    '02_international_comma.csv',
    _lines([
      'Customer,Order,Amount,Country',
      'Example Store,ORD-001,19.95,Germany',
      'Sample Market,ORD-002,1200.50,Austria',
      'Demo Trading,ORD-003,-4.25,Switzerland',
    ]),
  );

  _writeUtf8(
    directory,
    '03_bank_tab.csv',
    _lines([
      'Buchungstag\tKontonummer\tBetrag\tText',
      '14.07.2026\t0012345678\t-42,90\tKartenzahlung Musterladen',
      '15.07.2026\t0012345678\t1500,00\tGehalt Beispiel GmbH',
      '16.07.2026\t0012345678\t-8,50\tGebühr Testbank',
    ]),
  );

  _writeWindows1252(
    directory,
    '04_datev_windows1252.csv',
    _lines([
      'Buchungsschlüssel;Kontobezeichnung;Betrag;Text',
      '1000;Büromaterial;49,95;Münchner Bürobedarf €',
      '1200;Erlöse;249,00;Prüfauftrag Österreich',
      '1400;Gebühren;-5,50;Überweisung Rückläufer',
    ]),
  );

  _writeUtf8(
    directory,
    '05_shop_products.csv',
    _lines([
      'SKU;Artikelnummer;EAN;PLZ;Preis;Bestand',
      'SKU-001;0004711;4006381333931;01234;12,90;8',
      'SKU-002;0004712;4006381333948;06789;4,50;25',
      'SKU-003;0004713;4006381333955;10115;109,00;3',
    ]),
  );

  _writeUtf8(
    directory,
    '06_bank_transactions.csv',
    _lines([
      'IBAN;Buchungsdatum;Verwendungszweck;Betrag',
      'DE00123456789012345678;14.07.2026;"Miete; Juli";-850,00',
      'DE00987654321098765432;15.07.2026;Rechnung TEST-42;125,75',
      'DE00111122223333444455;16.07.2026;Erstattung;19,99',
    ]),
  );

  _writeUtf8(
    directory,
    '07_quoted_special_fields.csv',
    _lines([
      'Name;Kommentar;Wert',
      'Muster GmbH;"Rabatt; Sonderaktion";10,00',
      'Beispiel AG;"Sie schrieb ""Bitte prüfen""";20,00',
      'Test KG;"Erste Zeile\r\nZweite Zeile";30,00',
    ]),
  );

  _writeUtf8(
    directory,
    '08_unclosed_quote.csv',
    _lines([
      'Name;Kommentar;Betrag',
      'Musterfirma;"Dieses Feld endet nicht;12,50',
    ]),
  );

  _writeUtf8(
    directory,
    '09_inconsistent_columns.csv',
    _lines([
      'Name;Betrag;Ort',
      'Muster GmbH;12;Berlin',
      'Beispiel AG;8',
      'Test KG;19;Hamburg;zusätzlich',
      'Demo OHG;5;Köln',
    ]),
  );

  _writeUtf8(
    directory,
    '10_empty_duplicate_headers.csv',
    _lines([
      'Name;;Name;Betrag',
      'Muster GmbH;Nord;A-100;12,50',
      'Beispiel AG;Süd;A-101;18,90',
    ]),
  );

  _writeUtf8(
    directory,
    '11_without_header.csv',
    _lines([
      'A100;Berlin;12,50',
      'A101;Hamburg;8,20',
      'A102;Köln;19,90',
      'A103;München;5,00',
    ]),
  );

  final largeRows = <String>['ID;Bezeichnung;Betrag;PLZ'];
  for (var index = 1; index <= 650; index++) {
    final amount =
        '${index * 3},${(index * 7 % 100).toString().padLeft(2, '0')}';
    largeRows.add(
      'ID-${index.toString().padLeft(4, '0')};Testzeile $index;$amount;${(10000 + index).toString().padLeft(5, '0')}',
    );
  }
  _writeUtf8(directory, '12_large_650_rows.csv', _lines(largeRows));

  stdout.writeln('12 manuelle CSV-Fixtures in $_outputDirectory erzeugt.');
}

String _lines(List<String> lines) => '${lines.join('\r\n')}\r\n';

void _writeUtf8(
  Directory directory,
  String name,
  String content, {
  bool includeBom = false,
}) {
  final bytes = <int>[
    if (includeBom) ...[0xef, 0xbb, 0xbf],
    ...utf8.encode(content),
  ];
  File('${directory.path}/$name').writeAsBytesSync(bytes, flush: true);
}

void _writeWindows1252(Directory directory, String name, String content) {
  final bytes = <int>[];
  for (final rune in content.runes) {
    if (rune == 0x20ac) {
      bytes.add(0x80);
    } else if (rune <= 0xff) {
      bytes.add(rune);
    } else {
      throw FormatException('Nicht als Windows-1252 abbildbar: U+$rune');
    }
  }
  File('${directory.path}/$name').writeAsBytesSync(bytes, flush: true);
}
