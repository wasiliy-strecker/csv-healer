import 'dart:async';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:csv_healer_core/csv_healer_core.dart';
import 'package:path/path.dart' as path;

import '../../profiles/domain/repair_profile.dart';
import '../domain/batch_file_gateway.dart';
import '../domain/batch_models.dart';

class BatchCancellationToken {
  bool _cancelRequested = false;

  bool get isCancellationRequested => _cancelRequested;

  void cancel() => _cancelRequested = true;
}

class BatchProcessResult {
  const BatchProcessResult({
    required this.inspection,
    required this.bytes,
    required this.requiresReview,
  });

  final CsvInspection inspection;
  final Uint8List? bytes;
  final bool requiresReview;
}

abstract interface class BatchProcessor {
  Future<BatchProcessResult> process(Uint8List bytes, RepairProfile profile);
}

class IsolateBatchProcessor implements BatchProcessor {
  const IsolateBatchProcessor();

  @override
  Future<BatchProcessResult> process(Uint8List bytes, RepairProfile profile) {
    return Isolate.run(() {
      const engine = CsvHealerEngine();
      final result = engine.analyze(
        bytes,
        hasHeaderOverride: profile.headerPolicy.override,
      );
      final requiresReview = result.inspection.warnings.any(
        (warning) => _structuralWarningTypes.contains(warning.type),
      );
      if (requiresReview) {
        return BatchProcessResult(
          inspection: result.inspection,
          bytes: null,
          requiresReview: true,
        );
      }
      final decimalColumns = profile.autoConvertNumericColumns
          ? result.inspection.columns
                .where(
                  (column) =>
                      column.isNumericCandidate &&
                      !column.isProtected &&
                      column.detectedDecimalSeparator !=
                          profile.decimalSeparator,
                )
                .map((column) => column.index)
                .toSet()
          : <int>{};
      return BatchProcessResult(
        inspection: result.inspection,
        bytes: Uint8List.fromList(
          engine.export(
            result.document,
            result.inspection,
            profile.exportOptions,
            decimalColumns: decimalColumns,
          ),
        ),
        requiresReview: false,
      );
    });
  }
}

const _structuralWarningTypes = {
  CsvWarningType.inconsistentColumnCount,
  CsvWarningType.malformedQuotes,
  CsvWarningType.emptyHeader,
  CsvWarningType.duplicateHeader,
};

class BatchRunner {
  const BatchRunner({
    required this.fileGateway,
    this.processor = const IsolateBatchProcessor(),
    this.maxConcurrentFiles = 2,
  }) : assert(maxConcurrentFiles > 0);

  final BatchFileGateway fileGateway;
  final BatchProcessor processor;
  final int maxConcurrentFiles;

  Future<List<BatchJob>> run({
    required List<BatchJob> jobs,
    required String outputDirectory,
    required RepairProfile profile,
    required BatchCancellationToken cancellationToken,
    required void Function(List<BatchJob> jobs) onChanged,
  }) async {
    var nextIndex = 0;
    final working = List<BatchJob>.of(jobs);
    final reservedPaths = <String>{};
    final namingLock = _AsyncLock();

    void update(int index, BatchJob job) {
      working[index] = job;
      onChanged(List<BatchJob>.unmodifiable(working));
    }

    Future<void> worker() async {
      while (!cancellationToken.isCancellationRequested) {
        final index = nextIndex;
        if (index >= working.length) return;
        nextIndex += 1;
        final job = working[index];
        update(index, job.copyWith(status: BatchJobStatus.analyzing));
        try {
          final bytes = await _readAll(job.source.openRead());
          final result = await processor.process(bytes, profile);
          if (result.requiresReview) {
            update(
              index,
              job.copyWith(
                status: BatchJobStatus.reviewRequired,
                warnings: result.inspection.warnings,
              ),
            );
            continue;
          }
          update(
            index,
            job.copyWith(
              status: BatchJobStatus.exporting,
              warnings: result.inspection.warnings,
            ),
          );
          final outputPath = await namingLock.protect(
            () => _uniqueOutputPath(
              job,
              outputDirectory,
              profile.fileSuffix,
              reservedPaths,
            ),
          );
          await fileGateway.write(outputPath, result.bytes!);
          update(
            index,
            job.copyWith(
              status: BatchJobStatus.completed,
              warnings: result.inspection.warnings,
              outputPath: outputPath,
            ),
          );
        } on Object catch (error) {
          update(
            index,
            job.copyWith(
              status: BatchJobStatus.failed,
              errorMessage:
                  'Datei konnte nicht verarbeitet werden (${error.runtimeType}).',
            ),
          );
        }
      }
    }

    final workerCount = math.min(maxConcurrentFiles, working.length);
    await Future.wait(List.generate(workerCount, (_) => worker()));
    if (cancellationToken.isCancellationRequested) {
      for (var index = 0; index < working.length; index++) {
        if (working[index].status == BatchJobStatus.queued) {
          working[index] = working[index].copyWith(
            status: BatchJobStatus.cancelled,
          );
        }
      }
      onChanged(List<BatchJob>.unmodifiable(working));
    }
    return List<BatchJob>.unmodifiable(working);
  }

  Future<String> _uniqueOutputPath(
    BatchJob job,
    String directory,
    String suffix,
    Set<String> reserved,
  ) async {
    final sourceBase = path.basenameWithoutExtension(job.source.displayName);
    var counter = 1;
    while (true) {
      final number = counter == 1 ? '' : '_$counter';
      final candidate = path.join(directory, '$sourceBase$suffix$number.csv');
      final normalized = path.normalize(path.absolute(candidate));
      final sourcePath = job.source.path;
      final isSource =
          sourcePath != null &&
          path.equals(normalized, path.normalize(path.absolute(sourcePath)));
      if (!isSource &&
          !reserved.contains(normalized) &&
          !await fileGateway.exists(candidate)) {
        reserved.add(normalized);
        return candidate;
      }
      counter += 1;
    }
  }

  Future<Uint8List> _readAll(Stream<List<int>> stream) async {
    final builder = BytesBuilder(copy: false);
    await for (final chunk in stream) {
      builder.add(chunk);
    }
    return builder.takeBytes();
  }
}

class _AsyncLock {
  Future<void> _tail = Future.value();

  Future<T> protect<T>(Future<T> Function() action) {
    final result = Completer<T>();
    _tail = _tail.then((_) async {
      try {
        result.complete(await action());
      } on Object catch (error, stackTrace) {
        result.completeError(error, stackTrace);
      }
    });
    return result.future;
  }
}
