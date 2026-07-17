import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../healer/domain/csv_file_gateways.dart';
import '../../profiles/domain/repair_profile.dart';
import '../data/file_selector_batch_gateway.dart';
import '../domain/batch_file_gateway.dart';
import '../domain/batch_models.dart';
import 'batch_runner.dart';

final batchFileGatewayProvider = Provider<BatchFileGateway>(
  (ref) => const FileSelectorBatchFileGateway(),
);

final batchProcessorProvider = Provider<BatchProcessor>(
  (ref) => const IsolateBatchProcessor(),
);

final batchRunnerProvider = Provider<BatchRunner>(
  (ref) => BatchRunner(
    fileGateway: ref.watch(batchFileGatewayProvider),
    processor: ref.watch(batchProcessorProvider),
  ),
);

final batchControllerProvider =
    NotifierProvider<BatchController, BatchRunState>(BatchController.new);

class BatchController extends Notifier<BatchRunState> {
  BatchCancellationToken? _cancellationToken;

  @override
  BatchRunState build() => const BatchRunState();

  Future<void> selectFiles() async {
    if (state.isRunning) return;
    final sources = await ref.read(batchFileGatewayProvider).selectCsvFiles();
    addSources(sources);
  }

  void addSources(Iterable<CsvInputSource> sources) {
    if (state.isRunning) return;
    final existing = state.jobs
        .map((job) => job.source.path ?? job.source.displayName)
        .toSet();
    final additions = <BatchJob>[];
    for (final source in sources) {
      final identity = source.path ?? source.displayName;
      if (!existing.add(identity)) continue;
      additions.add(
        BatchJob(
          id: '${DateTime.now().microsecondsSinceEpoch}-${additions.length}',
          source: source,
        ),
      );
    }
    state = state.copyWith(
      jobs: [...state.jobs, ...additions],
      message: additions.isEmpty
          ? 'Keine neuen CSV-Dateien hinzugefügt.'
          : null,
    );
  }

  void removeJob(String id) {
    if (state.isRunning) return;
    state = state.copyWith(
      jobs: state.jobs.where((job) => job.id != id).toList(),
      message: null,
    );
  }

  Future<void> selectOutputDirectory() async {
    if (state.isRunning) return;
    final directory = await ref
        .read(batchFileGatewayProvider)
        .selectOutputDirectory();
    if (directory != null) {
      state = state.copyWith(outputDirectory: directory, message: null);
    }
  }

  void setProfile(RepairProfile profile) {
    if (state.isRunning) return;
    state = state.copyWith(profile: profile, message: null);
  }

  Future<void> start() async {
    if (state.isRunning || state.jobs.isEmpty) return;
    final directory = state.outputDirectory;
    if (directory == null) {
      state = state.copyWith(
        message: 'Bitte zuerst einen Ausgabeordner auswählen.',
      );
      return;
    }
    final jobs = state.jobs
        .map((job) => BatchJob(id: job.id, source: job.source))
        .toList();
    final token = BatchCancellationToken();
    _cancellationToken = token;
    state = state.copyWith(
      jobs: jobs,
      isRunning: true,
      cancelRequested: false,
      message: null,
    );
    final finalJobs = await ref
        .read(batchRunnerProvider)
        .run(
          jobs: jobs,
          outputDirectory: directory,
          profile: state.profile,
          cancellationToken: token,
          onChanged: (updated) {
            state = state.copyWith(jobs: updated);
          },
        );
    _cancellationToken = null;
    final completed = finalJobs
        .where((job) => job.status == BatchJobStatus.completed)
        .length;
    state = state.copyWith(
      jobs: finalJobs,
      isRunning: false,
      cancelRequested: false,
      message: token.isCancellationRequested
          ? 'Stapelverarbeitung abgebrochen. Laufende Dateien wurden sicher beendet.'
          : '$completed von ${finalJobs.length} Dateien exportiert.',
    );
  }

  void cancel() {
    if (!state.isRunning) return;
    _cancellationToken?.cancel();
    state = state.copyWith(cancelRequested: true);
  }

  void reset() {
    if (state.isRunning) return;
    state = BatchRunState(profile: state.profile);
  }
}
