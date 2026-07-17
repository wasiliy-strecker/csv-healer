import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as path;

import '../../healer/data/file_selector_csv_gateways.dart';
import '../../profiles/application/profiles_controller.dart';
import '../../profiles/domain/repair_profile.dart';
import '../../../shared/presentation/local_csv_drop_target.dart';
import '../application/batch_controller.dart';
import '../domain/batch_models.dart';

class BatchScreen extends ConsumerStatefulWidget {
  const BatchScreen({super.key});

  @override
  ConsumerState<BatchScreen> createState() => _BatchScreenState();
}

class _BatchScreenState extends ConsumerState<BatchScreen> {
  bool _dragging = false;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(batchControllerProvider);
    final controller = ref.read(batchControllerProvider.notifier);
    final profiles =
        ref.watch(profilesControllerProvider).value ??
        BuiltInRepairProfiles.all;
    final selectedProfile =
        profiles.any((profile) => profile.id == state.profile.id)
        ? profiles.firstWhere((profile) => profile.id == state.profile.id)
        : profiles.first;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Stapelverarbeitung'),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 24),
            child: Chip(
              avatar: Icon(Icons.lock_outline, size: 18),
              label: Text('100 % lokal'),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: LocalCsvDropTarget(
          enabled: !state.isRunning,
          onEntered: () => setState(() => _dragging = true),
          onExited: () => setState(() => _dragging = false),
          onFiles: (files) async {
            setState(() => _dragging = false);
            final accepted = files.where((file) {
              final extension = path.extension(file.name).toLowerCase();
              return extension == '.csv' || extension == '.txt';
            });
            final sources = await Future.wait(
              accepted.map((file) async {
                return XFileCsvInputSource(
                  file: file,
                  sizeInBytes: await file.length(),
                );
              }),
            );
            controller.addSources(sources);
          },
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1100),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Mehrere CSV-Dateien mit einem sicheren Profil reparieren.',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Verdächtige Dateien werden nicht exportiert und blockieren den restlichen Stapel nicht.',
                      ),
                      const SizedBox(height: 20),
                      _DropArea(
                        dragging: _dragging,
                        enabled: !state.isRunning,
                        fileCount: state.jobs.length,
                        onPick: controller.selectFiles,
                      ),
                      const SizedBox(height: 16),
                      _BatchConfiguration(
                        state: state,
                        profiles: profiles,
                        selectedProfile: selectedProfile,
                        onProfileChanged: controller.setProfile,
                        onChooseDirectory: controller.selectOutputDirectory,
                      ),
                      if (state.message != null) ...[
                        const SizedBox(height: 12),
                        _BatchMessage(message: state.message!),
                      ],
                      if (state.jobs.isNotEmpty) ...[
                        const SizedBox(height: 20),
                        _BatchProgress(state: state),
                        const SizedBox(height: 12),
                        for (final job in state.jobs) ...[
                          _BatchJobTile(
                            job: job,
                            canRemove: !state.isRunning,
                            onRemove: () => controller.removeJob(job.id),
                          ),
                          const SizedBox(height: 8),
                        ],
                        const SizedBox(height: 12),
                        _BatchActions(
                          state: state,
                          onStart: controller.start,
                          onCancel: controller.cancel,
                          onReset: controller.reset,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DropArea extends StatelessWidget {
  const _DropArea({
    required this.dragging,
    required this.enabled,
    required this.fileCount,
    required this.onPick,
  });

  final bool dragging;
  final bool enabled;
  final int fileCount;
  final Future<void> Function() onPick;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AnimatedContainer(
      key: const Key('batchDropArea'),
      duration: const Duration(milliseconds: 160),
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: dragging ? scheme.primaryContainer : scheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: dragging ? scheme.primary : scheme.outlineVariant,
          width: dragging ? 2 : 1,
        ),
      ),
      child: Column(
        children: [
          Icon(
            dragging
                ? Icons.file_download_outlined
                : Icons.upload_file_outlined,
            size: 42,
            color: scheme.primary,
          ),
          const SizedBox(height: 12),
          Text(
            dragging
                ? 'CSV-Dateien hier ablegen'
                : fileCount == 0
                ? 'CSV-Dateien hineinziehen oder auswählen'
                : '$fileCount Dateien ausgewählt',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          const Text(
            'Unterstützt .csv und .txt · maximal 2 Dateien gleichzeitig',
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            key: const Key('selectBatchFilesButton'),
            onPressed: enabled ? onPick : null,
            icon: const Icon(Icons.folder_open),
            label: const Text('Dateien auswählen'),
          ),
        ],
      ),
    );
  }
}

class _BatchConfiguration extends StatelessWidget {
  const _BatchConfiguration({
    required this.state,
    required this.profiles,
    required this.selectedProfile,
    required this.onProfileChanged,
    required this.onChooseDirectory,
  });

  final BatchRunState state;
  final List<RepairProfile> profiles;
  final RepairProfile selectedProfile;
  final ValueChanged<RepairProfile> onProfileChanged;
  final Future<void> Function() onChooseDirectory;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final profileField = DropdownButtonFormField<String>(
              key: const Key('batchProfileDropdown'),
              initialValue: selectedProfile.id,
              decoration: const InputDecoration(labelText: 'Reparaturprofil'),
              items: profiles
                  .map(
                    (profile) => DropdownMenuItem(
                      value: profile.id,
                      child: Text(profile.name),
                    ),
                  )
                  .toList(),
              onChanged: state.isRunning
                  ? null
                  : (id) => onProfileChanged(
                      profiles.firstWhere((profile) => profile.id == id),
                    ),
            );
            final outputField = OutlinedButton.icon(
              key: const Key('selectOutputDirectoryButton'),
              onPressed: state.isRunning ? null : onChooseDirectory,
              icon: const Icon(Icons.folder_outlined),
              label: Text(
                state.outputDirectory == null
                    ? 'Ausgabeordner wählen'
                    : path.basename(state.outputDirectory!),
                overflow: TextOverflow.ellipsis,
              ),
            );
            if (constraints.maxWidth < 680) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  profileField,
                  const SizedBox(height: 12),
                  outputField,
                ],
              );
            }
            return Row(
              children: [
                Expanded(child: profileField),
                const SizedBox(width: 16),
                Expanded(child: outputField),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _BatchProgress extends StatelessWidget {
  const _BatchProgress({required this.state});

  final BatchRunState state;

  @override
  Widget build(BuildContext context) {
    final progress = state.jobs.isEmpty
        ? 0.0
        : state.terminalCount / state.jobs.length;
    return Semantics(
      label:
          '${state.terminalCount} von ${state.jobs.length} Dateien verarbeitet',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                'Fortschritt',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
              ),
              const Spacer(),
              Text('${state.terminalCount} / ${state.jobs.length}'),
            ],
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            key: const Key('batchProgressIndicator'),
            value: progress,
          ),
        ],
      ),
    );
  }
}

class _BatchJobTile extends StatelessWidget {
  const _BatchJobTile({
    required this.job,
    required this.canRemove,
    required this.onRemove,
  });

  final BatchJob job;
  final bool canRemove;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (icon, color) = switch (job.status) {
      BatchJobStatus.completed => (Icons.check_circle_outline, scheme.primary),
      BatchJobStatus.reviewRequired => (
        Icons.fact_check_outlined,
        const Color(0xFF9A6700),
      ),
      BatchJobStatus.failed => (Icons.error_outline, scheme.error),
      BatchJobStatus.cancelled => (Icons.cancel_outlined, scheme.outline),
      BatchJobStatus.analyzing ||
      BatchJobStatus.exporting => (Icons.sync, scheme.primary),
      BatchJobStatus.queued => (Icons.schedule, scheme.outline),
    };
    final detail =
        job.errorMessage ??
        (job.status == BatchJobStatus.reviewRequired
            ? job.warnings
                  .where((warning) => warning.severity.name == 'warning')
                  .map((warning) => warning.message)
                  .join(' · ')
            : job.outputPath == null
            ? null
            : path.basename(job.outputPath!));
    return Card(
      child: ListTile(
        leading: Icon(icon, color: color),
        title: Text(
          job.source.displayName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(job.status.label, style: TextStyle(color: color)),
            if (detail != null && detail.isNotEmpty)
              Text(detail, maxLines: 2, overflow: TextOverflow.ellipsis),
          ],
        ),
        trailing: canRemove
            ? IconButton(
                tooltip: 'Aus Stapel entfernen',
                onPressed: onRemove,
                icon: const Icon(Icons.close),
              )
            : null,
      ),
    );
  }
}

class _BatchActions extends StatelessWidget {
  const _BatchActions({
    required this.state,
    required this.onStart,
    required this.onCancel,
    required this.onReset,
  });

  final BatchRunState state;
  final Future<void> Function() onStart;
  final VoidCallback onCancel;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.end,
      spacing: 12,
      runSpacing: 12,
      children: [
        if (!state.isRunning)
          OutlinedButton.icon(
            onPressed: onReset,
            icon: const Icon(Icons.restart_alt),
            label: const Text('Stapel leeren'),
          ),
        if (state.isRunning)
          OutlinedButton.icon(
            key: const Key('cancelBatchButton'),
            onPressed: state.cancelRequested ? null : onCancel,
            icon: const Icon(Icons.stop_circle_outlined),
            label: Text(
              state.cancelRequested ? 'Abbruch angefordert' : 'Abbrechen',
            ),
          )
        else
          FilledButton.icon(
            key: const Key('startBatchButton'),
            onPressed: state.jobs.isEmpty ? null : onStart,
            icon: const Icon(Icons.play_arrow),
            label: const Text('Stapel starten'),
          ),
      ],
    );
  }
}

class _BatchMessage extends StatelessWidget {
  const _BatchMessage({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Theme.of(context).colorScheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            const Icon(Icons.info_outline),
            const SizedBox(width: 10),
            Expanded(child: Text(message)),
          ],
        ),
      ),
    );
  }
}
