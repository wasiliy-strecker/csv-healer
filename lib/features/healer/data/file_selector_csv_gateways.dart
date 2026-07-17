import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:path/path.dart' as path;

import '../domain/csv_file_gateways.dart';

const _csvTypes = <XTypeGroup>[
  XTypeGroup(label: 'CSV-Dateien', extensions: <String>['csv', 'txt']),
];

/// Native file picker implementation shared across supported Flutter targets.
class FileSelectorCsvImportGateway implements CsvImportGateway {
  const FileSelectorCsvImportGateway();

  @override
  Future<CsvInputSource?> selectCsv() async {
    final file = await openFile(acceptedTypeGroups: _csvTypes);
    if (file == null) return null;
    final size = await file.length();
    return XFileCsvInputSource(file: file, sizeInBytes: size);
  }
}

class FileSelectorCsvExportGateway implements CsvExportGateway {
  const FileSelectorCsvExportGateway();

  @override
  Future<CsvExportTarget?> selectTarget({required String suggestedName}) async {
    final location = await getSaveLocation(
      acceptedTypeGroups: _csvTypes,
      suggestedName: suggestedName,
    );
    if (location == null) return null;
    return CsvExportTarget(
      path: location.path,
      displayName: path.basename(location.path),
    );
  }

  @override
  Future<void> write(CsvExportTarget target, Uint8List bytes) async {
    final file = XFile.fromData(
      bytes,
      mimeType: 'text/csv',
      name: target.displayName,
    );
    await file.saveTo(target.path);
  }
}

class XFileCsvInputSource implements CsvInputSource {
  const XFileCsvInputSource({required this.file, required this.sizeInBytes});

  final XFile file;

  @override
  final int sizeInBytes;

  @override
  String get displayName => file.name;

  @override
  String? get path => file.path.isEmpty ? null : file.path;

  @override
  Stream<List<int>> openRead() => file.openRead();
}
