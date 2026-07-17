import 'package:csv_healer_core/csv_healer_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:two_dimensional_scrollables/two_dimensional_scrollables.dart';

import '../application/csv_healer_controller.dart';
import '../application/csv_healer_state.dart';

part 'components/analysis_workspace.dart';
part 'components/csv_preview.dart';
part 'components/export_panel.dart';
part 'components/healer_shared_widgets.dart';

/// Interactive workspace for repairing one CSV file.
class CsvHealerScreen extends ConsumerWidget {
  const CsvHealerScreen({
    super.key,
    this.appName = 'CSV Healer',
    this.editionLabel,
    this.workspaceBanner,
  });

  final String appName;
  final String? editionLabel;
  final Widget? workspaceBanner;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(csvHealerControllerProvider);
    final controller = ref.read(csvHealerControllerProvider.notifier);
    final editionBadge = switch (editionLabel) {
      final label? => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: Chip(
          key: const Key('editionBadge'),
          label: Text(label),
          visualDensity: VisualDensity.compact,
        ),
      ),
      null => null,
    };
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 24,
        title: Text(appName),
        actions: [
          ?editionBadge,
          const Padding(
            padding: EdgeInsets.only(right: 24),
            child: _PrivacyBadge(),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            ?workspaceBanner,
            Expanded(
              child: Stack(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
                    child: state.hasDocument
                        ? _Workspace(state: state, controller: controller)
                        : _EmptyState(
                            loading: state.isBusy,
                            errorMessage: state.errorMessage,
                            onOpen: controller.openCsv,
                          ),
                  ),
                  if (state.isBusy)
                    Positioned.fill(
                      child: ColoredBox(
                        color: Theme.of(
                          context,
                        ).colorScheme.surface.withValues(alpha: 0.62),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 360),
                            child: Card(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 28,
                                  vertical: 22,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.5,
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    Flexible(
                                      child: Text(
                                        state.status ==
                                                CsvWorkflowStatus.exporting
                                            ? 'CSV wird exportiert …'
                                            : 'CSV wird lokal analysiert …',
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PrivacyBadge extends StatelessWidget {
  const _PrivacyBadge();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (MediaQuery.sizeOf(context).width < 600) {
      return IconButton(
        tooltip: '100 % lokal – keine Datei-Uploads',
        onPressed: null,
        icon: Icon(Icons.lock_outline, color: scheme.primary),
      );
    }
    return Tooltip(
      message: 'Dateien werden ausschließlich auf diesem Gerät verarbeitet.',
      child: Chip(
        avatar: const Icon(Icons.lock_outline, size: 18),
        label: const Text('100 % lokal'),
        side: BorderSide(color: scheme.primary.withValues(alpha: 0.25)),
        backgroundColor: scheme.primaryContainer.withValues(alpha: 0.55),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.loading,
    required this.errorMessage,
    required this.onOpen,
  });

  final bool loading;
  final String? errorMessage;
  final Future<void> Function() onOpen;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: SingleChildScrollView(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(40),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 76,
                    height: 76,
                    decoration: BoxDecoration(
                      color: scheme.primaryContainer,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Icon(
                      Icons.table_chart_outlined,
                      size: 40,
                      color: scheme.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'CSV-Dateien zuverlässig reparieren',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Für Excel, DATEV, Shops und Banken. Trennzeichen, Encoding und Zahlenformate werden automatisch geprüft.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: scheme.onSurfaceVariant,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 28),
                  FilledButton.icon(
                    key: const Key('openCsvButton'),
                    onPressed: loading ? null : onOpen,
                    icon: const Icon(Icons.folder_open),
                    label: const Text('CSV-Datei öffnen'),
                  ),
                  if (errorMessage != null) ...[
                    const SizedBox(height: 20),
                    _MessageBanner(
                      icon: Icons.error_outline,
                      message: errorMessage!,
                      isError: true,
                    ),
                  ],
                  const SizedBox(height: 24),
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.cloud_off_outlined, size: 18),
                      SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          'Keine Uploads, keine Analyse-Dienste, keine Telemetrie.',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
