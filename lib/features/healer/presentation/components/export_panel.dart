part of '../csv_healer_screen.dart';

class _SettingsPanel extends StatelessWidget {
  const _SettingsPanel({required this.state, required this.controller});

  final CsvHealerState state;
  final CsvHealerController controller;

  @override
  Widget build(BuildContext context) {
    final inspection = state.inspection!;
    final visibleWarnings = inspection.warnings
        .where((warning) => warning.type != CsvWarningType.decimalCandidate)
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ExportConfigurationCard(state: state, controller: controller),
        const SizedBox(height: 12),
        _PlannedChangesCard(state: state, controller: controller),
        const SizedBox(height: 12),
        _ExportActionCard(state: state, controller: controller),
        const SizedBox(height: 12),
        _SectionCard(
          title: 'Prüfergebnis',
          icon:
              visibleWarnings.any(
                (warning) => warning.severity == CsvWarningSeverity.warning,
              )
              ? Icons.warning_amber_outlined
              : Icons.check_circle_outline,
          child: visibleWarnings.isEmpty
              ? const Text('Keine auffälligen Probleme erkannt.')
              : Column(
                  children: [
                    for (final warning in visibleWarnings)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              warning.severity == CsvWarningSeverity.warning
                                  ? Icons.warning_amber_rounded
                                  : Icons.info_outline,
                              size: 19,
                            ),
                            const SizedBox(width: 9),
                            Expanded(child: Text(warning.message)),
                          ],
                        ),
                      ),
                  ],
                ),
        ),
        const SizedBox(height: 12),
        _SectionCard(
          title: 'Datei verstehen',
          icon: Icons.tune,
          child: SwitchListTile.adaptive(
            key: const Key('headerSwitch'),
            contentPadding: EdgeInsets.zero,
            title: const Text('Erste Zeile ist Kopfzeile'),
            subtitle: Text(
              inspection.hasHeader
                  ? 'Spaltennamen werden nicht als Daten exportiert.'
                  : 'Es werden neutrale Spaltennamen angezeigt.',
            ),
            value: inspection.hasHeader,
            onChanged: state.isBusy ? null : controller.setHasHeader,
          ),
        ),
      ],
    );
  }
}

class _ExportConfigurationCard extends StatelessWidget {
  const _ExportConfigurationCard({
    required this.state,
    required this.controller,
  });

  final CsvHealerState state;
  final CsvHealerController controller;

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      title: '1. Exportziel wählen',
      icon: Icons.flag_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Das Ziel bestimmt Trennzeichen, Zeichenkodierung und Zahlenformat.',
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<CsvExportPreset>(
            key: ValueKey('exportPreset_${state.exportPreset.name}'),
            initialValue: state.exportPreset,
            decoration: const InputDecoration(labelText: 'Exportziel'),
            items: [
              for (final preset in CsvExportPreset.values)
                DropdownMenuItem(value: preset, child: Text(preset.label)),
            ],
            onChanged: state.isBusy
                ? null
                : (preset) {
                    if (preset != null) controller.setExportPreset(preset);
                  },
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<CsvDelimiter>(
            key: ValueKey(
              'exportDelimiter_${state.exportOptions.delimiter.name}',
            ),
            initialValue: state.exportOptions.delimiter,
            decoration: const InputDecoration(labelText: 'Trennzeichen'),
            items: [
              for (final delimiter in CsvDelimiter.values)
                DropdownMenuItem(
                  value: delimiter,
                  child: Text(delimiter.label),
                ),
            ],
            onChanged: state.isBusy
                ? null
                : (delimiter) {
                    if (delimiter != null) {
                      controller.setCustomDelimiter(delimiter);
                    }
                  },
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<DecimalSeparator>(
            key: ValueKey(
              'exportDecimal_${state.exportOptions.decimalSeparator.name}',
            ),
            initialValue: state.exportOptions.decimalSeparator,
            decoration: const InputDecoration(labelText: 'Dezimaltrennzeichen'),
            items: [
              for (final separator in DecimalSeparator.values)
                DropdownMenuItem(
                  value: separator,
                  child: Text(separator.label),
                ),
            ],
            onChanged: state.isBusy
                ? null
                : (separator) {
                    if (separator != null) {
                      controller.setCustomDecimalSeparator(separator);
                    }
                  },
          ),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: const Text('UTF-8 BOM hinzufügen'),
            subtitle: const Text('Empfohlen für deutsches Excel.'),
            value: state.exportOptions.includeBom,
            onChanged: state.isBusy ? null : controller.setCustomBom,
          ),
        ],
      ),
    );
  }
}

class _PlannedChangesCard extends StatelessWidget {
  const _PlannedChangesCard({required this.state, required this.controller});

  final CsvHealerState state;
  final CsvHealerController controller;

  @override
  Widget build(BuildContext context) {
    final candidates = state.inspection!.columns
        .where((column) => column.isNumericCandidate && !column.isProtected)
        .toList();
    final actionable = candidates
        .where(
          (column) =>
              column.detectedDecimalSeparator !=
              state.exportOptions.decimalSeparator,
        )
        .toList();
    return _SectionCard(
      key: const Key('plannedChangesCard'),
      title: '2. Geplante Anpassungen',
      icon: Icons.compare_arrows,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (candidates.isEmpty)
            const Text('Keine Spalten mit Dezimalzahlen erkannt.')
          else if (actionable.isEmpty) ...[
            const Text(
              'Keine Zahlenumwandlung nötig.',
              key: Key('noDecimalConversionNeeded'),
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              'Die erkannten Dezimalzahlen verwenden bereits Dezimal-${state.exportOptions.decimalSeparator.label} des gewählten Exportziels.',
            ),
          ] else ...[
            Text(
              'Für ${state.exportPreset.label} sind folgende Anpassungen verfügbar. Aktiviere bewusst, was exportiert werden soll.',
            ),
            const SizedBox(height: 8),
            for (final column in actionable)
              CheckboxListTile(
                key: ValueKey('decimalColumn_${column.index}'),
                dense: true,
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: state.selectedDecimalColumns.contains(column.index),
                onChanged: state.isBusy
                    ? null
                    : (value) => controller.toggleDecimalColumn(
                        column.index,
                        value ?? false,
                      ),
                title: Text(
                  '${_columnName(column)} beim Export umwandeln',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(_exampleText(column)),
              ),
          ],
          const SizedBox(height: 12),
          const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.shield_outlined, size: 18),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Text-, Datums- und Kennungsspalten werden nicht angeboten und bleiben unverändert.',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _columnName(ColumnProfile column) {
    return column.name.isEmpty ? 'Spalte ${column.index + 1}' : column.name;
  }

  String _exampleText(ColumnProfile column) {
    final sourceSeparator = column.detectedDecimalSeparator;
    if (sourceSeparator == null) return 'Zahlenformat anpassen';
    for (final row in state.previewRows) {
      if (column.index >= row.length) continue;
      final source = row[column.index];
      final converted = const CsvExporter().convertDecimalValue(
        source,
        sourceSeparator,
        state.exportOptions.decimalSeparator,
      );
      if (source != converted) {
        return 'Erkannt: Dezimal-${sourceSeparator.label} · Beispiel: $source → $converted';
      }
    }
    return 'Erkannt: Dezimal-${sourceSeparator.label}';
  }
}

class _ExportActionCard extends StatelessWidget {
  const _ExportActionCard({required this.state, required this.controller});

  final CsvHealerState state;
  final CsvHealerController controller;

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      title: '3. Speichern',
      icon: Icons.save_alt,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Die Originaldatei wird nur nach ausdrücklicher Bestätigung überschrieben.',
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            key: const Key('exportCsvButton'),
            onPressed: state.isBusy ? null : () => _export(context),
            icon: const Icon(Icons.save_alt),
            label: const Text('CSV speichern'),
          ),
        ],
      ),
    );
  }

  Future<void> _export(BuildContext context) async {
    final outcome = await controller.requestExport();
    if (!context.mounted ||
        outcome != CsvExportOutcome.requiresOriginalOverwrite) {
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.warning_amber_rounded),
        title: const Text('Originaldatei überschreiben?'),
        content: const Text(
          'Als Speicherziel wurde die geöffnete Originaldatei gewählt. Dieser Schritt kann nicht rückgängig gemacht werden.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Abbrechen'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Original überschreiben'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await controller.confirmOriginalOverwrite();
    } else {
      controller.cancelOriginalOverwrite();
    }
  }
}
