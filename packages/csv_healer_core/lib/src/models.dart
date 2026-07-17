enum CsvTextEncoding { utf8, utf8Bom, windows1252 }

extension CsvTextEncodingLabel on CsvTextEncoding {
  String get label => switch (this) {
    CsvTextEncoding.utf8 => 'UTF-8',
    CsvTextEncoding.utf8Bom => 'UTF-8 mit BOM',
    CsvTextEncoding.windows1252 => 'Windows-1252',
  };
}

enum CsvDelimiter { semicolon, comma, tab }

extension CsvDelimiterValue on CsvDelimiter {
  String get character => switch (this) {
    CsvDelimiter.semicolon => ';',
    CsvDelimiter.comma => ',',
    CsvDelimiter.tab => '\t',
  };

  String get label => switch (this) {
    CsvDelimiter.semicolon => 'Semikolon',
    CsvDelimiter.comma => 'Komma',
    CsvDelimiter.tab => 'Tab',
  };
}

enum DecimalSeparator { comma, point }

extension DecimalSeparatorValue on DecimalSeparator {
  String get character => this == DecimalSeparator.comma ? ',' : '.';
  String get label => this == DecimalSeparator.comma ? 'Komma' : 'Punkt';
}

enum CsvColumnType {
  empty,
  text,
  identifier,
  integer,
  decimal,
  date,
  iban,
  mixed,
}

enum CsvWarningType {
  inconsistentColumnCount,
  encodingFallback,
  possibleEncodingIssue,
  emptyHeader,
  duplicateHeader,
  decimalCandidate,
  malformedQuotes,
}

enum CsvWarningSeverity { info, warning }

class CsvWarning {
  const CsvWarning({
    required this.type,
    required this.severity,
    required this.message,
    this.rowIndexes = const [],
    this.columnIndexes = const [],
  });

  final CsvWarningType type;
  final CsvWarningSeverity severity;
  final String message;
  final List<int> rowIndexes;
  final List<int> columnIndexes;
}

class ColumnProfile {
  const ColumnProfile({
    required this.index,
    required this.name,
    required this.detectedType,
    required this.nonEmptyValueCount,
    required this.numericValueCount,
    required this.isNumericCandidate,
    required this.isProtected,
    this.detectedDecimalSeparator,
    this.protectionReason,
  });

  final int index;
  final String name;
  final CsvColumnType detectedType;
  final int nonEmptyValueCount;
  final int numericValueCount;
  final bool isNumericCandidate;
  final bool isProtected;
  final DecimalSeparator? detectedDecimalSeparator;
  final String? protectionReason;
}

class CsvDocument {
  CsvDocument({
    required List<List<String>> rows,
    required this.encoding,
    required this.delimiter,
  }) : rows = List.unmodifiable(rows.map(List<String>.unmodifiable));

  final List<List<String>> rows;
  final CsvTextEncoding encoding;
  final CsvDelimiter delimiter;
}

class CsvInspection {
  CsvInspection({
    required this.encoding,
    required this.delimiter,
    required this.hasHeader,
    required this.rowCount,
    required this.dataRowCount,
    required this.columnCount,
    required List<String> headers,
    required List<ColumnProfile> columns,
    required List<CsvWarning> warnings,
  }) : headers = List.unmodifiable(headers),
       columns = List.unmodifiable(columns),
       warnings = List.unmodifiable(warnings);

  final CsvTextEncoding encoding;
  final CsvDelimiter delimiter;
  final bool hasHeader;
  final int rowCount;
  final int dataRowCount;
  final int columnCount;
  final List<String> headers;
  final List<ColumnProfile> columns;
  final List<CsvWarning> warnings;
}

class CsvAnalysisResult {
  const CsvAnalysisResult({required this.document, required this.inspection});

  final CsvDocument document;
  final CsvInspection inspection;
}

class CsvExportOptions {
  const CsvExportOptions({
    required this.delimiter,
    required this.includeBom,
    required this.decimalSeparator,
  });

  final CsvDelimiter delimiter;
  final bool includeBom;
  final DecimalSeparator decimalSeparator;

  CsvExportOptions copyWith({
    CsvDelimiter? delimiter,
    bool? includeBom,
    DecimalSeparator? decimalSeparator,
  }) {
    return CsvExportOptions(
      delimiter: delimiter ?? this.delimiter,
      includeBom: includeBom ?? this.includeBom,
      decimalSeparator: decimalSeparator ?? this.decimalSeparator,
    );
  }
}
