import 'package:csv_healer_core/csv_healer_core.dart';

import '../../healer/domain/csv_file_gateways.dart';
import '../../profiles/domain/repair_profile.dart';

enum BatchJobStatus {
  queued,
  analyzing,
  exporting,
  completed,
  reviewRequired,
  failed,
  cancelled,
}

extension BatchJobStatusLabel on BatchJobStatus {
  String get label => switch (this) {
    BatchJobStatus.queued => 'Bereit',
    BatchJobStatus.analyzing => 'Wird analysiert',
    BatchJobStatus.exporting => 'Wird exportiert',
    BatchJobStatus.completed => 'Fertig',
    BatchJobStatus.reviewRequired => 'Prüfung erforderlich',
    BatchJobStatus.failed => 'Fehlgeschlagen',
    BatchJobStatus.cancelled => 'Abgebrochen',
  };
}

class BatchJob {
  const BatchJob({
    required this.id,
    required this.source,
    this.status = BatchJobStatus.queued,
    this.warnings = const [],
    this.outputPath,
    this.errorMessage,
  });

  final String id;
  final CsvInputSource source;
  final BatchJobStatus status;
  final List<CsvWarning> warnings;
  final String? outputPath;
  final String? errorMessage;

  BatchJob copyWith({
    BatchJobStatus? status,
    List<CsvWarning>? warnings,
    String? outputPath,
    String? errorMessage,
  }) {
    return BatchJob(
      id: id,
      source: source,
      status: status ?? this.status,
      warnings: warnings ?? this.warnings,
      outputPath: outputPath ?? this.outputPath,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }
}

class BatchRunState {
  const BatchRunState({
    this.jobs = const [],
    this.profile = BuiltInRepairProfiles.excelGermany,
    this.outputDirectory,
    this.isRunning = false,
    this.cancelRequested = false,
    this.message,
  });

  final List<BatchJob> jobs;
  final RepairProfile profile;
  final String? outputDirectory;
  final bool isRunning;
  final bool cancelRequested;
  final String? message;

  int get completedCount =>
      jobs.where((job) => job.status == BatchJobStatus.completed).length;
  int get terminalCount => jobs
      .where(
        (job) => switch (job.status) {
          BatchJobStatus.completed ||
          BatchJobStatus.reviewRequired ||
          BatchJobStatus.failed ||
          BatchJobStatus.cancelled => true,
          _ => false,
        },
      )
      .length;

  BatchRunState copyWith({
    List<BatchJob>? jobs,
    RepairProfile? profile,
    Object? outputDirectory = _unset,
    bool? isRunning,
    bool? cancelRequested,
    Object? message = _unset,
  }) {
    return BatchRunState(
      jobs: jobs ?? this.jobs,
      profile: profile ?? this.profile,
      outputDirectory: identical(outputDirectory, _unset)
          ? this.outputDirectory
          : outputDirectory as String?,
      isRunning: isRunning ?? this.isRunning,
      cancelRequested: cancelRequested ?? this.cancelRequested,
      message: identical(message, _unset) ? this.message : message as String?,
    );
  }
}

const _unset = Object();
