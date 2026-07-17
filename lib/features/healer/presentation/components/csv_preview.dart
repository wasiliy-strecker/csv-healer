part of '../csv_healer_screen.dart';

class _PreviewCard extends StatelessWidget {
  const _PreviewCard({required this.state});

  final CsvHealerState state;

  @override
  Widget build(BuildContext context) {
    final inspection = state.inspection!;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 15, 18, 12),
            child: Row(
              children: [
                Text(
                  'Vorschau',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const Spacer(),
                Text(
                  state.previewRows.length < inspection.dataRowCount
                      ? 'Erste ${state.previewRows.length} von ${inspection.dataRowCount}'
                      : '${inspection.dataRowCount} Datenzeilen',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: inspection.columnCount == 0
                ? const Center(child: Text('Die Datei enthält keine Daten.'))
                : _CsvTable(
                    columns: inspection.columns,
                    rows: state.previewRows,
                  ),
          ),
        ],
      ),
    );
  }
}

class _CsvTable extends StatelessWidget {
  const _CsvTable({required this.columns, required this.rows});

  final List<ColumnProfile> columns;
  final List<List<String>> rows;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return TableView.builder(
      pinnedRowCount: 1,
      pinnedColumnCount: 1,
      columnCount: columns.length + 1,
      rowCount: rows.length + 1,
      columnBuilder: (index) => TableSpan(
        extent: FixedTableSpanExtent(index == 0 ? 64 : 180),
        foregroundDecoration: TableSpanDecoration(
          border: TableSpanBorder(
            trailing: BorderSide(color: scheme.outlineVariant),
          ),
        ),
      ),
      rowBuilder: (index) => TableSpan(
        extent: FixedTableSpanExtent(index == 0 ? 68 : 42),
        backgroundDecoration: TableSpanDecoration(
          color: index == 0
              ? scheme.primaryContainer
              : index.isEven
              ? scheme.surfaceContainerLowest
              : scheme.surface,
          border: TableSpanBorder(
            trailing: BorderSide(color: scheme.outlineVariant),
          ),
        ),
      ),
      cellBuilder: (context, vicinity) {
        final row = vicinity.row;
        final column = vicinity.column;
        if (row == 0 && column > 0) {
          final profile = columns[column - 1];
          final name = profile.name.isEmpty ? '(leer)' : profile.name;
          final typeLabel = _columnTypeLabel(profile);
          return TableViewCell(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              child: Semantics(
                header: true,
                label: '$name, erkannt als $typeLabel',
                child: SelectionArea(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Erkannt als: $typeLabel',
                        key: ValueKey('columnType_${profile.index}'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: scheme.onPrimaryContainer.withValues(
                            alpha: 0.72,
                          ),
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }
        final text = row == 0
            ? '#'
            : column == 0
            ? '$row'
            : column - 1 < rows[row - 1].length
            ? rows[row - 1][column - 1]
            : '';
        return TableViewCell(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Align(
              alignment: column == 0
                  ? Alignment.centerRight
                  : Alignment.centerLeft,
              child: SelectionArea(
                child: Text(
                  text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: row == 0
                      ? const TextStyle(fontWeight: FontWeight.w700)
                      : null,
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  String _columnTypeLabel(ColumnProfile profile) {
    return switch (profile.detectedType) {
      CsvColumnType.empty => 'Leer',
      CsvColumnType.text => 'Text',
      CsvColumnType.identifier => 'Kennung',
      CsvColumnType.integer => 'Ganzzahl',
      CsvColumnType.decimal =>
        profile.detectedDecimalSeparator == null
            ? 'Dezimalzahl'
            : 'Dezimalzahl · ${profile.detectedDecimalSeparator!.label}',
      CsvColumnType.date => 'Datum',
      CsvColumnType.iban => 'IBAN',
      CsvColumnType.mixed => 'Gemischt',
    };
  }
}
