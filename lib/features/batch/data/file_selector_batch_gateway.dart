import 'dart:io';
import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';

import '../../healer/data/file_selector_csv_gateways.dart';
import '../../healer/domain/csv_file_gateways.dart';
import '../domain/batch_file_gateway.dart';

const _batchCsvTypes = <XTypeGroup>[
  XTypeGroup(label: 'CSV-Dateien', extensions: <String>['csv', 'txt']),
];

class FileSelectorBatchFileGateway implements BatchFileGateway {
  const FileSelectorBatchFileGateway();

  @override
  Future<List<CsvInputSource>> selectCsvFiles() async {
    final files = await openFiles(acceptedTypeGroups: _batchCsvTypes);
    return Future.wait(
      files.map((file) async {
        return XFileCsvInputSource(
          file: file,
          sizeInBytes: await file.length(),
        );
      }),
    );
  }

  @override
  Future<String?> selectOutputDirectory() => getDirectoryPath();

  @override
  Future<bool> exists(String filePath) => File(filePath).exists();

  @override
  Future<void> write(String filePath, Uint8List bytes) async {
    final file = File(filePath);
    await file.create(exclusive: true);
    final handle = await file.open(mode: FileMode.writeOnly);
    try {
      await handle.writeFrom(bytes);
      await handle.flush();
    } on Object {
      await handle.close();
      await file.delete();
      rethrow;
    }
    await handle.close();
  }
}
