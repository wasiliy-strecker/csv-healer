import 'package:csv_healer_core/csv_healer_core.dart';

enum HeaderPolicy { automatic, firstRow, noHeader }

extension HeaderPolicyLabel on HeaderPolicy {
  String get label => switch (this) {
    HeaderPolicy.automatic => 'Automatisch erkennen',
    HeaderPolicy.firstRow => 'Erste Zeile ist Kopfzeile',
    HeaderPolicy.noHeader => 'Keine Kopfzeile',
  };

  bool? get override => switch (this) {
    HeaderPolicy.automatic => null,
    HeaderPolicy.firstRow => true,
    HeaderPolicy.noHeader => false,
  };
}

class RepairProfile {
  const RepairProfile({
    required this.id,
    required this.name,
    required this.headerPolicy,
    required this.delimiter,
    required this.includeBom,
    required this.decimalSeparator,
    required this.autoConvertNumericColumns,
    required this.fileSuffix,
    this.isBuiltIn = false,
  });

  final String id;
  final String name;
  final HeaderPolicy headerPolicy;
  final CsvDelimiter delimiter;
  final bool includeBom;
  final DecimalSeparator decimalSeparator;
  final bool autoConvertNumericColumns;
  final String fileSuffix;
  final bool isBuiltIn;

  CsvExportOptions get exportOptions => CsvExportOptions(
    delimiter: delimiter,
    includeBom: includeBom,
    decimalSeparator: decimalSeparator,
  );

  RepairProfile copyWith({
    String? id,
    String? name,
    HeaderPolicy? headerPolicy,
    CsvDelimiter? delimiter,
    bool? includeBom,
    DecimalSeparator? decimalSeparator,
    bool? autoConvertNumericColumns,
    String? fileSuffix,
    bool? isBuiltIn,
  }) {
    return RepairProfile(
      id: id ?? this.id,
      name: name ?? this.name,
      headerPolicy: headerPolicy ?? this.headerPolicy,
      delimiter: delimiter ?? this.delimiter,
      includeBom: includeBom ?? this.includeBom,
      decimalSeparator: decimalSeparator ?? this.decimalSeparator,
      autoConvertNumericColumns:
          autoConvertNumericColumns ?? this.autoConvertNumericColumns,
      fileSuffix: fileSuffix ?? this.fileSuffix,
      isBuiltIn: isBuiltIn ?? this.isBuiltIn,
    );
  }

  Map<String, Object> toJson() => {
    'id': id,
    'name': name,
    'headerPolicy': headerPolicy.name,
    'delimiter': delimiter.name,
    'includeBom': includeBom,
    'decimalSeparator': decimalSeparator.name,
    'autoConvertNumericColumns': autoConvertNumericColumns,
    'fileSuffix': fileSuffix,
  };

  factory RepairProfile.fromJson(Map<String, Object?> json) {
    final id = json['id'];
    final name = json['name'];
    final suffix = json['fileSuffix'];
    if (id is! String || id.isEmpty || name is! String || name.trim().isEmpty) {
      throw const FormatException('Profil-ID oder -Name fehlt.');
    }
    if (suffix is! String || !isValidFileSuffix(suffix)) {
      throw const FormatException('Ungültiges Dateisuffix.');
    }
    return RepairProfile(
      id: id,
      name: name.trim(),
      headerPolicy: _enumByName(HeaderPolicy.values, json['headerPolicy']),
      delimiter: _enumByName(CsvDelimiter.values, json['delimiter']),
      includeBom: json['includeBom'] as bool? ?? true,
      decimalSeparator: _enumByName(
        DecimalSeparator.values,
        json['decimalSeparator'],
      ),
      autoConvertNumericColumns:
          json['autoConvertNumericColumns'] as bool? ?? true,
      fileSuffix: suffix,
    );
  }

  static bool isValidFileSuffix(String value) {
    return value.isNotEmpty &&
        value.length <= 40 &&
        !RegExp(r'[\\/:*?"<>|]').hasMatch(value);
  }

  static T _enumByName<T extends Enum>(List<T> values, Object? value) {
    if (value is! String) throw const FormatException('Enum-Wert fehlt.');
    return values.firstWhere(
      (item) => item.name == value,
      orElse: () => throw FormatException('Unbekannter Wert: $value'),
    );
  }
}

abstract final class BuiltInRepairProfiles {
  static const excelGermany = RepairProfile(
    id: 'excel-germany',
    name: 'Excel Deutschland',
    headerPolicy: HeaderPolicy.automatic,
    delimiter: CsvDelimiter.semicolon,
    includeBom: true,
    decimalSeparator: DecimalSeparator.comma,
    autoConvertNumericColumns: true,
    fileSuffix: '_repariert',
    isBuiltIn: true,
  );

  static const international = RepairProfile(
    id: 'international',
    name: 'International',
    headerPolicy: HeaderPolicy.automatic,
    delimiter: CsvDelimiter.comma,
    includeBom: false,
    decimalSeparator: DecimalSeparator.point,
    autoConvertNumericColumns: true,
    fileSuffix: '_repaired',
    isBuiltIn: true,
  );

  static const all = [excelGermany, international];
}
