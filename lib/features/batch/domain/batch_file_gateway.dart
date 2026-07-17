import 'dart:typed_data';

import '../../healer/domain/csv_file_gateways.dart';

abstract interface class BatchFileGateway {
  Future<List<CsvInputSource>> selectCsvFiles();

  Future<String?> selectOutputDirectory();

  Future<bool> exists(String filePath);

  Future<void> write(String filePath, Uint8List bytes);
}
