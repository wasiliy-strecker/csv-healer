import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:csv_healer/csv_healer.dart';
import 'package:csv_healer_core/csv_healer_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;

void main() {
  test('skips structurally suspicious files and continues the batch', () async {
    final gateway = _MemoryBatchGateway();
    final runner = BatchRunner(fileGateway: gateway);
    final jobs = [
      _job('valid.csv', 'Name;Betrag\nAnna;1,20'),
      _job('broken.csv', 'Name;Betrag\nAnna;1,20\nBob'),
    ];

    final result = await runner.run(
      jobs: jobs,
      outputDirectory: '/output',
      profile: BuiltInRepairProfiles.international,
      cancellationToken: BatchCancellationToken(),
      onChanged: (_) {},
    );

    expect(result[0].status, BatchJobStatus.completed);
    expect(result[1].status, BatchJobStatus.reviewRequired);
    expect(result[1].outputPath, isNull);
    expect(gateway.writes, hasLength(1));
    expect(utf8.decode(gateway.writes.values.single), contains('Anna,1.20'));
  });

  test('uses collision-safe names and never overwrites an original', () async {
    final outputDirectory = path.join(path.separator, 'output');
    final gateway = _MemoryBatchGateway(
      existing: {path.join(outputDirectory, 'orders_repariert.csv')},
    );
    final runner = BatchRunner(fileGateway: gateway);

    final result = await runner.run(
      jobs: [
        _job(
          'orders.csv',
          'Name;Wert\nA;1',
          path: path.join(outputDirectory, 'orders.csv'),
        ),
      ],
      outputDirectory: outputDirectory,
      profile: BuiltInRepairProfiles.excelGermany,
      cancellationToken: BatchCancellationToken(),
      onChanged: (_) {},
    );

    final expectedPath = path.join(outputDirectory, 'orders_repariert_2.csv');
    expect(result.single.outputPath, expectedPath);
    expect(gateway.writes.keys, [expectedPath]);
  });

  test(
    'reserves distinct names for concurrent files with equal names',
    () async {
      final outputDirectory = path.join(path.separator, 'output');
      final gateway = _MemoryBatchGateway();
      final runner = BatchRunner(
        fileGateway: gateway,
        processor: _TrackingProcessor(),
      );

      final result = await runner.run(
        jobs: [
          _job(
            'orders.csv',
            'Name;Wert\nA;1',
            path: path.join(path.separator, 'a', 'orders.csv'),
          ),
          _job(
            'orders.csv',
            'Name;Wert\nB;2',
            path: path.join(path.separator, 'b', 'orders.csv'),
          ),
        ],
        outputDirectory: outputDirectory,
        profile: BuiltInRepairProfiles.excelGermany,
        cancellationToken: BatchCancellationToken(),
        onChanged: (_) {},
      );

      expect(result.map((job) => job.outputPath).toSet(), {
        path.join(outputDirectory, 'orders_repariert.csv'),
        path.join(outputDirectory, 'orders_repariert_2.csv'),
      });
      expect(gateway.writes, hasLength(2));
    },
  );

  test('processes no more than two files concurrently', () async {
    final processor = _TrackingProcessor();
    final gateway = _MemoryBatchGateway();
    final runner = BatchRunner(fileGateway: gateway, processor: processor);

    final result = await runner.run(
      jobs: List.generate(
        6,
        (index) => _job('$index.csv', 'Name;Wert\nA;$index'),
      ),
      outputDirectory: '/output',
      profile: BuiltInRepairProfiles.excelGermany,
      cancellationToken: BatchCancellationToken(),
      onChanged: (_) {},
    );

    expect(processor.maximumActive, 2);
    expect(
      result.every((job) => job.status == BatchJobStatus.completed),
      isTrue,
    );
  });

  test('cancellation finishes in-flight work and cancels the queue', () async {
    final processor = _BlockingProcessor();
    final gateway = _MemoryBatchGateway();
    final runner = BatchRunner(fileGateway: gateway, processor: processor);
    final token = BatchCancellationToken();
    final future = runner.run(
      jobs: List.generate(
        5,
        (index) => _job('$index.csv', 'Name;Wert\nA;$index'),
      ),
      outputDirectory: '/output',
      profile: BuiltInRepairProfiles.excelGermany,
      cancellationToken: token,
      onChanged: (_) {},
    );
    await processor.twoFilesStarted.future;

    token.cancel();
    processor.release.complete();
    final result = await future;

    expect(
      result.where((job) => job.status == BatchJobStatus.completed),
      hasLength(2),
    );
    expect(
      result.where((job) => job.status == BatchJobStatus.cancelled),
      hasLength(3),
    );
  });

  test('isolates a processor failure and exports remaining files', () async {
    final gateway = _MemoryBatchGateway();
    final runner = BatchRunner(
      fileGateway: gateway,
      processor: _FailingProcessor(),
    );

    final result = await runner.run(
      jobs: [_job('bad.csv', 'FAIL'), _job('good.csv', 'Name;Wert\nA;1')],
      outputDirectory: '/output',
      profile: BuiltInRepairProfiles.excelGermany,
      cancellationToken: BatchCancellationToken(),
      onChanged: (_) {},
    );

    expect(result[0].status, BatchJobStatus.failed);
    expect(result[1].status, BatchJobStatus.completed);
    expect(gateway.writes, hasLength(1));
  });
}

BatchJob _job(String name, String csv, {String? path}) {
  return BatchJob(
    id: name,
    source: _MemorySource(name, utf8.encode(csv), path: path),
  );
}

class _MemorySource implements CsvInputSource {
  _MemorySource(this.displayName, List<int> bytes, {this.path})
    : _bytes = Uint8List.fromList(bytes);

  final Uint8List _bytes;

  @override
  final String displayName;

  @override
  final String? path;

  @override
  int get sizeInBytes => _bytes.length;

  @override
  Stream<List<int>> openRead() => Stream.value(_bytes);
}

class _MemoryBatchGateway implements BatchFileGateway {
  _MemoryBatchGateway({Set<String>? existing})
    : existing = existing ?? <String>{};

  final Set<String> existing;
  final writes = <String, Uint8List>{};

  @override
  Future<bool> exists(String filePath) async => existing.contains(filePath);

  @override
  Future<List<CsvInputSource>> selectCsvFiles() async => const [];

  @override
  Future<String?> selectOutputDirectory() async => '/output';

  @override
  Future<void> write(String filePath, Uint8List bytes) async {
    writes[filePath] = bytes;
    existing.add(filePath);
  }
}

class _TrackingProcessor implements BatchProcessor {
  int active = 0;
  int maximumActive = 0;

  @override
  Future<BatchProcessResult> process(
    Uint8List bytes,
    RepairProfile profile,
  ) async {
    active += 1;
    if (active > maximumActive) maximumActive = active;
    await Future<void>.delayed(const Duration(milliseconds: 20));
    active -= 1;
    return _successfulResult(bytes);
  }
}

class _BlockingProcessor implements BatchProcessor {
  final release = Completer<void>();
  final twoFilesStarted = Completer<void>();
  int started = 0;

  @override
  Future<BatchProcessResult> process(
    Uint8List bytes,
    RepairProfile profile,
  ) async {
    started += 1;
    if (started == 2) twoFilesStarted.complete();
    await release.future;
    return _successfulResult(bytes);
  }
}

class _FailingProcessor implements BatchProcessor {
  @override
  Future<BatchProcessResult> process(
    Uint8List bytes,
    RepairProfile profile,
  ) async {
    if (utf8.decode(bytes) == 'FAIL') throw const FormatException('broken');
    return _successfulResult(bytes);
  }
}

BatchProcessResult _successfulResult(Uint8List bytes) {
  return BatchProcessResult(
    inspection: CsvInspection(
      encoding: CsvTextEncoding.utf8,
      delimiter: CsvDelimiter.semicolon,
      hasHeader: true,
      rowCount: 2,
      dataRowCount: 1,
      columnCount: 2,
      headers: const ['Name', 'Wert'],
      columns: const [],
      warnings: const [],
    ),
    bytes: bytes,
    requiresReview: false,
  );
}
