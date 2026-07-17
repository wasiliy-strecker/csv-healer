import 'dart:typed_data';

/// Local input abstraction that never exposes file contents to a network API.
abstract interface class CsvInputSource {
  String get displayName;
  String? get path;
  int? get sizeInBytes;
  Stream<List<int>> openRead();
}

abstract interface class CsvImportGateway {
  Future<CsvInputSource?> selectCsv();
}

class CsvExportTarget {
  const CsvExportTarget({required this.path, required this.displayName});

  final String path;
  final String displayName;
}

abstract interface class CsvExportGateway {
  Future<CsvExportTarget?> selectTarget({required String suggestedName});
  Future<void> write(CsvExportTarget target, Uint8List bytes);
}
