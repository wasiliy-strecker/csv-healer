import 'dart:math' as math;

import 'package:csv/csv.dart';

import 'models.dart';
import 'text_decoder.dart';

class CsvAnalyzer {
  const CsvAnalyzer({this.textDecoder = const CsvTextDecoder()});

  final CsvTextDecoder textDecoder;

  CsvAnalysisResult analyze(List<int> bytes, {bool? hasHeaderOverride}) {
    final decoded = textDecoder.decode(bytes);
    final delimiter = _detectDelimiter(decoded.text);
    final rawRows = Csv(
      fieldDelimiter: delimiter.character,
      autoDetect: false,
      dynamicTyping: false,
      skipEmptyLines: true,
    ).decode(decoded.text);
    final rows = rawRows
        .map((row) => row.map((value) => value?.toString() ?? '').toList())
        .toList();
    final document = CsvDocument(
      rows: rows,
      encoding: decoded.encoding,
      delimiter: delimiter,
    );
    return CsvAnalysisResult(
      document: document,
      inspection: inspectDocument(
        document,
        hasHeaderOverride: hasHeaderOverride,
        hasPossibleEncodingIssues: decoded.hasPossibleIssues,
        hasMalformedQuotes: _hasUnclosedQuote(decoded.text),
      ),
    );
  }

  CsvInspection inspectDocument(
    CsvDocument document, {
    bool? hasHeaderOverride,
    bool hasPossibleEncodingIssues = false,
    bool hasMalformedQuotes = false,
  }) {
    final rows = document.rows;
    final expectedColumns = _mostCommonColumnCount(rows);
    final hasHeader = hasHeaderOverride ?? _detectHeader(rows, expectedColumns);
    final headers = _buildHeaders(rows, expectedColumns, hasHeader);
    final dataRows = hasHeader && rows.isNotEmpty
        ? rows.skip(1).toList()
        : rows;
    final columns = _profileColumns(dataRows, headers, expectedColumns);
    final warnings = <CsvWarning>[];

    final inconsistentRows = <int>[];
    for (var index = 0; index < rows.length; index++) {
      if (rows[index].length != expectedColumns) {
        inconsistentRows.add(index + 1);
      }
    }
    if (inconsistentRows.isNotEmpty) {
      final preview = inconsistentRows.take(5).join(', ');
      warnings.add(
        CsvWarning(
          type: CsvWarningType.inconsistentColumnCount,
          severity: CsvWarningSeverity.warning,
          message:
              '${inconsistentRows.length} Zeile(n) haben eine abweichende Spaltenzahl (z. B. $preview).',
          rowIndexes: inconsistentRows,
        ),
      );
    }
    if (document.encoding == CsvTextEncoding.windows1252) {
      warnings.add(
        const CsvWarning(
          type: CsvWarningType.encodingFallback,
          severity: CsvWarningSeverity.info,
          message: 'Die Datei wurde als Windows-1252 interpretiert.',
        ),
      );
    }
    if (hasPossibleEncodingIssues) {
      warnings.add(
        const CsvWarning(
          type: CsvWarningType.possibleEncodingIssue,
          severity: CsvWarningSeverity.warning,
          message: 'Einige Bytes konnten nicht eindeutig dekodiert werden.',
        ),
      );
    }
    if (hasMalformedQuotes) {
      warnings.add(
        const CsvWarning(
          type: CsvWarningType.malformedQuotes,
          severity: CsvWarningSeverity.warning,
          message: 'Ein Anführungszeichen scheint nicht geschlossen zu sein.',
        ),
      );
    }
    if (hasHeader) {
      final empty = <int>[];
      final duplicate = <int>[];
      final seen = <String>{};
      for (var index = 0; index < headers.length; index++) {
        final normalized = headers[index].trim().toLowerCase();
        if (normalized.isEmpty) {
          empty.add(index);
        } else if (!seen.add(normalized)) {
          duplicate.add(index);
        }
      }
      if (empty.isNotEmpty) {
        warnings.add(
          CsvWarning(
            type: CsvWarningType.emptyHeader,
            severity: CsvWarningSeverity.warning,
            message: '${empty.length} Spaltenname(n) sind leer.',
            columnIndexes: empty,
          ),
        );
      }
      if (duplicate.isNotEmpty) {
        warnings.add(
          CsvWarning(
            type: CsvWarningType.duplicateHeader,
            severity: CsvWarningSeverity.warning,
            message: '${duplicate.length} Spaltenname(n) kommen mehrfach vor.',
            columnIndexes: duplicate,
          ),
        );
      }
    }
    final decimalColumns = columns
        .where((column) => column.isNumericCandidate)
        .map((column) => column.index)
        .toList();
    if (decimalColumns.isNotEmpty) {
      warnings.add(
        CsvWarning(
          type: CsvWarningType.decimalCandidate,
          severity: CsvWarningSeverity.info,
          message:
              '${decimalColumns.length} mögliche Dezimalspalte(n) wurden erkannt.',
          columnIndexes: decimalColumns,
        ),
      );
    }

    return CsvInspection(
      encoding: document.encoding,
      delimiter: document.delimiter,
      hasHeader: hasHeader,
      rowCount: rows.length,
      dataRowCount: math.max(0, rows.length - (hasHeader ? 1 : 0)),
      columnCount: expectedColumns,
      headers: headers,
      columns: columns,
      warnings: warnings,
    );
  }

  CsvDelimiter _detectDelimiter(String input) {
    var best = CsvDelimiter.semicolon;
    var bestScore = -1 << 30;
    for (final candidate in CsvDelimiter.values) {
      final rows = Csv(
        fieldDelimiter: candidate.character,
        autoDetect: false,
        dynamicTyping: false,
        skipEmptyLines: true,
      ).decode(input);
      final sample = rows.take(100).toList();
      final common = _mostCommonColumnCount(sample);
      final consistent = sample.where((row) => row.length == common).length;
      final inconsistent = sample.length - consistent;
      final score =
          (common > 1 ? 1000 : 0) +
          (consistent * 20) +
          (common * 5) -
          (inconsistent * 25);
      if (score > bestScore) {
        best = candidate;
        bestScore = score;
      }
    }
    return best;
  }

  int _mostCommonColumnCount(List<List<dynamic>> rows) {
    if (rows.isEmpty) return 0;
    final frequencies = <int, int>{};
    for (final row in rows) {
      frequencies.update(row.length, (value) => value + 1, ifAbsent: () => 1);
    }
    return frequencies.entries.reduce((left, right) {
      if (right.value > left.value) return right;
      if (right.value == left.value && right.key > left.key) return right;
      return left;
    }).key;
  }

  bool _detectHeader(List<List<String>> rows, int columnCount) {
    if (rows.length < 2 || columnCount == 0) return false;
    final first = rows.first;
    var score = 0;
    final normalized = first
        .map((value) => value.trim().toLowerCase())
        .toList();
    if (normalized.where((value) => value.isNotEmpty).toSet().length ==
        normalized.where((value) => value.isNotEmpty).length) {
      score++;
    }
    const headerWords = {
      'name',
      'datum',
      'date',
      'betrag',
      'preis',
      'price',
      'menge',
      'id',
      'iban',
      'artikel',
      'artikelnummer',
      'plz',
      'stadt',
      'ort',
      'beschreibung',
      'description',
    };
    if (normalized.any(headerWords.contains)) score += 2;
    final sample = rows.skip(1).take(20).toList();
    for (var column = 0; column < columnCount; column++) {
      final firstValue = column < first.length ? first[column].trim() : '';
      if (_isSimpleNumber(firstValue)) continue;
      final values = sample
          .where((row) => column < row.length)
          .map((row) => row[column].trim())
          .where((value) => value.isNotEmpty)
          .toList();
      if (values.isNotEmpty &&
          values.where(_isSimpleNumber).length >= values.length * 0.7) {
        score += 2;
      }
    }
    return score >= 2;
  }

  List<String> _buildHeaders(
    List<List<String>> rows,
    int columnCount,
    bool hasHeader,
  ) {
    return List.generate(columnCount, (index) {
      if (hasHeader && rows.isNotEmpty && index < rows.first.length) {
        return rows.first[index];
      }
      return 'Spalte ${index + 1}';
    });
  }

  List<ColumnProfile> _profileColumns(
    List<List<String>> rows,
    List<String> headers,
    int columnCount,
  ) {
    return List.generate(columnCount, (index) {
      final values = rows
          .where((row) => index < row.length)
          .map((row) => row[index].trim())
          .where((value) => value.isNotEmpty)
          .toList();
      final detectedType = _detectColumnType(headers[index], values);
      final protectionReason = _protectionReason(headers[index], values);
      var numericCount = 0;
      var commaCount = 0;
      var pointCount = 0;
      for (final value in values) {
        if (_isSimpleNumber(value)) {
          numericCount++;
          if (value.contains(',')) commaCount++;
          if (value.contains('.')) pointCount++;
        }
      }
      final decimalSeparator = commaCount == 0 && pointCount == 0
          ? null
          : commaCount >= pointCount
          ? DecimalSeparator.comma
          : DecimalSeparator.point;
      final ratio = values.isEmpty ? 0 : numericCount / values.length;
      final isCandidate =
          protectionReason == null &&
          values.isNotEmpty &&
          ratio >= 0.8 &&
          detectedType == CsvColumnType.decimal &&
          decimalSeparator != null;
      return ColumnProfile(
        index: index,
        name: headers[index],
        detectedType: detectedType,
        nonEmptyValueCount: values.length,
        numericValueCount: numericCount,
        isNumericCandidate: isCandidate,
        isProtected: protectionReason != null,
        detectedDecimalSeparator: decimalSeparator,
        protectionReason: protectionReason,
      );
    });
  }

  CsvColumnType _detectColumnType(String header, List<String> values) {
    if (values.isEmpty) return CsvColumnType.empty;

    final normalizedHeader = _normalizeHeader(header);
    if (_isIbanHeader(normalizedHeader)) return CsvColumnType.iban;
    if (_isDateHeader(normalizedHeader)) return CsvColumnType.date;
    if (_isIdentifierHeader(normalizedHeader)) {
      return CsvColumnType.identifier;
    }

    final ibanCount = values.where(_looksLikeIban).length;
    if (_hasStrongMajority(ibanCount, values.length)) {
      return CsvColumnType.iban;
    }

    final dateCount = values.where(_looksLikeDate).length;
    if (_hasStrongMajority(dateCount, values.length)) {
      return CsvColumnType.date;
    }

    final leadingZeroCount = values
        .where((value) => RegExp(r'^0\d+$').hasMatch(value))
        .length;
    if (leadingZeroCount >= values.length * 0.5) {
      return CsvColumnType.identifier;
    }

    final numericValues = values.where(_isSimpleNumber).toList();
    if (_hasStrongMajority(numericValues.length, values.length)) {
      final hasDecimal = numericValues.any(
        (value) => value.contains(',') || value.contains('.'),
      );
      return hasDecimal ? CsvColumnType.decimal : CsvColumnType.integer;
    }

    final textCount = values.where((value) {
      return !_looksLikeIban(value) &&
          !_looksLikeDate(value) &&
          !_isSimpleNumber(value);
    }).length;
    return _hasStrongMajority(textCount, values.length)
        ? CsvColumnType.text
        : CsvColumnType.mixed;
  }

  String? _protectionReason(String header, List<String> values) {
    final normalized = _normalizeHeader(header);
    if (_isIbanHeader(normalized)) return 'IBAN';
    if (_isDateHeader(normalized)) return 'Datumsfeld';
    if (_isIdentifierHeader(normalized)) return 'Kennung';
    if (values.any(_looksLikeIban)) return 'IBAN';
    if (values.any(_looksLikeDate)) return 'Datumswert';
    if (values.isNotEmpty &&
        values.where((value) => RegExp(r'^0\d+$').hasMatch(value)).length >=
            values.length * 0.5) {
      return 'Führende Null';
    }
    return null;
  }

  String _normalizeHeader(String header) {
    return header.toLowerCase().replaceAll(RegExp(r'[^a-z0-9äöüß]'), '');
  }

  bool _isIbanHeader(String normalizedHeader) {
    return normalizedHeader == 'iban' || normalizedHeader.endsWith('iban');
  }

  bool _isDateHeader(String normalizedHeader) {
    if (normalizedHeader == 'datum' || normalizedHeader.endsWith('datum')) {
      return true;
    }
    const englishDateHeaders = {
      'date',
      'invoicedate',
      'orderdate',
      'bookingdate',
      'transactiondate',
      'duedate',
      'createddate',
      'updateddate',
    };
    return englishDateHeaders.contains(normalizedHeader);
  }

  bool _isIdentifierHeader(String normalizedHeader) {
    const exactHeaders = {
      'id',
      'kennung',
      'artikel',
      'article',
      'artikelnummer',
      'artnr',
      'itemnumber',
      'sku',
      'ean',
      'plz',
      'postleitzahl',
      'rechnungsnummer',
      'invoicenumber',
    };
    if (exactHeaders.contains(normalizedHeader)) return true;
    if (normalizedHeader.endsWith('nummer') ||
        normalizedHeader.endsWith('number')) {
      return true;
    }
    return RegExp(
      r'(?:customer|client|product|article|item|order|invoice|contract|record|user)id$',
    ).hasMatch(normalizedHeader);
  }

  bool _hasStrongMajority(int matches, int total) {
    return total > 0 && matches / total >= 0.8;
  }

  bool _looksLikeIban(String value) {
    return RegExp(r'^[A-Z]{2}\d{2}[A-Z0-9]{10,30}$').hasMatch(value);
  }

  bool _isSimpleNumber(String value) {
    return RegExp(r'^[+-]?\d+(?:[.,]\d+)?$').hasMatch(value.trim());
  }

  bool _looksLikeDate(String value) {
    return RegExp(r'^\d{1,4}[-./]\d{1,2}[-./]\d{1,4}$').hasMatch(value);
  }

  bool _hasUnclosedQuote(String input) {
    var inQuotes = false;
    for (var index = 0; index < input.length; index++) {
      if (input[index] != '"') continue;
      if (inQuotes && index + 1 < input.length && input[index + 1] == '"') {
        index++;
      } else {
        inQuotes = !inQuotes;
      }
    }
    return inQuotes;
  }
}
