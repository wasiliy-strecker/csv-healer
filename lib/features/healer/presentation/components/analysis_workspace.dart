part of '../csv_healer_screen.dart';

class _Workspace extends StatefulWidget {
  const _Workspace({required this.state, required this.controller});

  final CsvHealerState state;
  final CsvHealerController controller;

  @override
  State<_Workspace> createState() => _WorkspaceState();
}

class _WorkspaceState extends State<_Workspace> {
  final _settingsScrollController = ScrollController();

  @override
  void dispose() {
    _settingsScrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final inspection = state.inspection!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _FileSummary(
          state: state,
          inspection: inspection,
          onOpen: widget.controller.openCsv,
        ),
        if (state.errorMessage != null || state.noticeMessage != null) ...[
          const SizedBox(height: 12),
          _MessageBanner(
            icon: state.errorMessage != null
                ? Icons.error_outline
                : Icons.check_circle_outline,
            message: state.errorMessage ?? state.noticeMessage!,
            isError: state.errorMessage != null,
            onDismiss: widget.controller.clearMessages,
          ),
        ],
        const SizedBox(height: 16),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final preview = _PreviewCard(state: state);
              final settings = _SettingsPanel(
                state: state,
                controller: widget.controller,
              );
              if (constraints.maxWidth >= 1040) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _AnalysisSummary(inspection: inspection),
                    const SizedBox(height: 16),
                    Expanded(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(child: preview),
                          const SizedBox(width: 16),
                          SizedBox(
                            width: 380,
                            child: SingleChildScrollView(
                              controller: _settingsScrollController,
                              child: settings,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              }
              return _CompactWorkspace(
                inspection: inspection,
                preview: preview,
                settings: settings,
                settingsScrollController: _settingsScrollController,
              );
            },
          ),
        ),
      ],
    );
  }
}

class _CompactWorkspace extends StatelessWidget {
  const _CompactWorkspace({
    required this.inspection,
    required this.preview,
    required this.settings,
    required this.settingsScrollController,
  });

  final CsvInspection inspection;
  final Widget preview;
  final Widget settings;
  final ScrollController settingsScrollController;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DefaultTabController(
      length: 2,
      child: Builder(
        builder: (context) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _AnalysisSummary(
              inspection: inspection,
              onShowDetails: () =>
                  DefaultTabController.of(context).animateTo(1),
            ),
            const SizedBox(height: 12),
            Material(
              color: scheme.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: scheme.outlineVariant),
              ),
              clipBehavior: Clip.antiAlias,
              child: TabBar(
                dividerHeight: 0,
                tabs: const [
                  Tab(
                    key: Key('compactPreviewTab'),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.table_chart_outlined, size: 19),
                        SizedBox(width: 8),
                        Text('Vorschau'),
                      ],
                    ),
                  ),
                  Tab(
                    key: Key('compactReviewTab'),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.fact_check_outlined, size: 19),
                        SizedBox(width: 8),
                        Flexible(child: Text('Prüfen & Exportieren')),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: TabBarView(
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  preview,
                  SingleChildScrollView(
                    controller: settingsScrollController,
                    padding: const EdgeInsets.only(bottom: 8),
                    child: settings,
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

class _AnalysisSummary extends StatelessWidget {
  const _AnalysisSummary({required this.inspection, this.onShowDetails});

  final CsvInspection inspection;
  final VoidCallback? onShowDetails;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final problemCount = inspection.warnings
        .where((warning) => warning.severity == CsvWarningSeverity.warning)
        .length;
    final noticeCount = inspection.warnings
        .where(
          (warning) =>
              warning.severity == CsvWarningSeverity.info &&
              warning.type != CsvWarningType.decimalCandidate,
        )
        .length;
    final hasProblems = problemCount > 0;
    final background = hasProblems
        ? const Color(0xFFFFF3CD)
        : scheme.primaryContainer;
    final foreground = hasProblems
        ? const Color(0xFF6B4600)
        : scheme.onPrimaryContainer;
    final title = hasProblems
        ? problemCount == 1
              ? '1 mögliches Problem erkannt'
              : '$problemCount mögliche Probleme erkannt'
        : 'Keine Probleme erkannt';
    final content = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          hasProblems
              ? Icons.warning_amber_rounded
              : Icons.check_circle_outline,
          color: foreground,
          size: 24,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                key: const Key('analysisStatusText'),
                style: TextStyle(
                  color: foreground,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                noticeCount == 0
                    ? 'Die Datei ist technisch lesbar.'
                    : noticeCount == 1
                    ? 'Die Datei ist lesbar. 1 zusätzlicher Hinweis.'
                    : 'Die Datei ist lesbar. $noticeCount zusätzliche Hinweise.',
                style: TextStyle(color: foreground),
              ),
            ],
          ),
        ),
      ],
    );
    return Card(
      key: const Key('analysisSummary'),
      color: background,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final action = onShowDetails == null
                ? null
                : TextButton.icon(
                    key: const Key('showReviewTabButton'),
                    onPressed: onShowDetails,
                    style: TextButton.styleFrom(foregroundColor: foreground),
                    icon: const Icon(Icons.arrow_forward, size: 18),
                    label: const Text('Prüfen & Exportieren'),
                  );
            if (action == null) return content;
            if (constraints.maxWidth < 580) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  content,
                  Align(alignment: Alignment.centerRight, child: action),
                ],
              );
            }
            return Row(
              children: [
                Expanded(child: content),
                const SizedBox(width: 12),
                action,
              ],
            );
          },
        ),
      ),
    );
  }
}

class _FileSummary extends StatelessWidget {
  const _FileSummary({
    required this.state,
    required this.inspection,
    required this.onOpen,
  });

  final CsvHealerState state;
  final CsvInspection inspection;
  final Future<void> Function() onOpen;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        child: Wrap(
          spacing: 12,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Icon(Icons.description_outlined, color: scheme.primary),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    state.fileName ?? 'CSV-Datei',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    _formatBytes(state.fileSizeInBytes),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            _InfoChip(
              icon: Icons.view_column_outlined,
              text: '${inspection.columnCount} Spalten',
            ),
            _InfoChip(
              icon: Icons.table_rows_outlined,
              text: '${inspection.dataRowCount} Datenzeilen',
            ),
            _InfoChip(icon: Icons.code, text: inspection.delimiter.label),
            _InfoChip(icon: Icons.translate, text: inspection.encoding.label),
            OutlinedButton.icon(
              key: const Key('replaceCsvButton'),
              onPressed: state.isBusy ? null : onOpen,
              icon: const Icon(Icons.folder_open, size: 19),
              label: const Text('Andere Datei'),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Chip(
      visualDensity: VisualDensity.compact,
      avatar: Icon(icon, size: 17),
      label: Text(text),
    );
  }
}
