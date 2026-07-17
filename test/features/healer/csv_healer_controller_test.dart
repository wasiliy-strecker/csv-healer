import 'dart:convert';
import 'dart:typed_data';

import 'package:csv_healer/csv_healer.dart';
import 'package:csv_healer_core/csv_healer_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('imports a CSV and limits preview to 500 data rows', () async {
    final csv = StringBuffer('Name;Betrag\n');
    for (var index = 0; index < 620; index++) {
      csv.writeln('Zeile $index;$index,50');
    }
    final importGateway = _FakeImportGateway(
      _MemorySource('large.csv', utf8.encode(csv.toString())),
    );
    final container = _container(importGateway: importGateway);
    addTearDown(container.dispose);

    await container.read(csvHealerControllerProvider.notifier).openCsv();

    final state = container.read(csvHealerControllerProvider);
    expect(state.status, CsvWorkflowStatus.ready);
    expect(state.inspection?.delimiter, CsvDelimiter.semicolon);
    expect(state.inspection?.dataRowCount, 620);
    expect(state.previewRows, hasLength(500));
  });

  test('cancelling the file dialog preserves the current document', () async {
    final gateway = _FakeImportGateway(
      _MemorySource('first.csv', utf8.encode('Name;Wert\nA;1')),
    );
    final container = _container(importGateway: gateway);
    addTearDown(container.dispose);
    final controller = container.read(csvHealerControllerProvider.notifier);
    await controller.openCsv();
    gateway.source = null;

    await controller.openCsv();

    expect(container.read(csvHealerControllerProvider).fileName, 'first.csv');
    expect(container.read(csvHealerControllerProvider).hasDocument, isTrue);
  });

  test('header can be overridden by the user', () async {
    final container = _container(
      importGateway: _FakeImportGateway(
        _MemorySource('rows.csv', utf8.encode('A;1\nB;2')),
      ),
    );
    addTearDown(container.dispose);
    final controller = container.read(csvHealerControllerProvider.notifier);
    await controller.openCsv();
    expect(
      container.read(csvHealerControllerProvider).status,
      CsvWorkflowStatus.ready,
    );

    await controller.setHasHeader(true);

    final current = container.read(csvHealerControllerProvider);
    expect(current.errorMessage, isNull);
    expect(current.status, CsvWorkflowStatus.ready);
    final inspection = current.inspection!;
    expect(inspection.hasHeader, isTrue);
    expect(inspection.headers, ['A', '1']);
    expect(inspection.dataRowCount, 1);
  });

  test('export presets set the documented values', () {
    final container = _container(importGateway: _FakeImportGateway(null));
    addTearDown(container.dispose);
    final controller = container.read(csvHealerControllerProvider.notifier);

    controller.setExportPreset(CsvExportPreset.international);
    var state = container.read(csvHealerControllerProvider);
    expect(state.exportOptions.delimiter, CsvDelimiter.comma);
    expect(state.exportOptions.includeBom, isFalse);
    expect(state.exportOptions.decimalSeparator, DecimalSeparator.point);

    controller.setExportPreset(CsvExportPreset.excelGermany);
    state = container.read(csvHealerControllerProvider);
    expect(state.exportOptions.delimiter, CsvDelimiter.semicolon);
    expect(state.exportOptions.includeBom, isTrue);
    expect(state.exportOptions.decimalSeparator, DecimalSeparator.comma);
  });

  test('preset changes keep only conversions needed by the target', () async {
    final container = _container(
      importGateway: _FakeImportGateway(
        _MemorySource('source.csv', utf8.encode('Name;Betrag\nA;1,20')),
      ),
    );
    addTearDown(container.dispose);
    final controller = container.read(csvHealerControllerProvider.notifier);
    await controller.openCsv();

    controller.toggleDecimalColumn(1, true);
    expect(
      container.read(csvHealerControllerProvider).selectedDecimalColumns,
      isEmpty,
    );

    controller.setExportPreset(CsvExportPreset.international);
    controller.toggleDecimalColumn(1, true);
    expect(container.read(csvHealerControllerProvider).selectedDecimalColumns, {
      1,
    });

    controller.setExportPreset(CsvExportPreset.excelGermany);
    expect(
      container.read(csvHealerControllerProvider).selectedDecimalColumns,
      isEmpty,
    );

    controller.setExportPreset(CsvExportPreset.international);
    expect(
      container.read(csvHealerControllerProvider).selectedDecimalColumns,
      isEmpty,
    );
  });

  test(
    'requires explicit confirmation before overwriting the source',
    () async {
      final exportGateway = _FakeExportGateway(
        const CsvExportTarget(
          path: '/tmp/source.csv',
          displayName: 'source.csv',
        ),
      );
      final container = _container(
        importGateway: _FakeImportGateway(
          _MemorySource(
            'source.csv',
            utf8.encode('Name;Betrag\nA;1,20'),
            path: '/tmp/source.csv',
          ),
        ),
        exportGateway: exportGateway,
      );
      addTearDown(container.dispose);
      final controller = container.read(csvHealerControllerProvider.notifier);
      await controller.openCsv();

      final outcome = await controller.requestExport();

      expect(outcome, CsvExportOutcome.requiresOriginalOverwrite);
      expect(exportGateway.writes, isEmpty);
      expect(
        await controller.confirmOriginalOverwrite(),
        CsvExportOutcome.saved,
      );
      expect(exportGateway.writes, hasLength(1));
    },
  );

  test('custom export writes selected decimal conversion locally', () async {
    final exportGateway = _FakeExportGateway(
      const CsvExportTarget(
        path: '/tmp/repaired.csv',
        displayName: 'repaired.csv',
      ),
    );
    final container = _container(
      importGateway: _FakeImportGateway(
        _MemorySource(
          'source.csv',
          utf8.encode('Name;Betrag\nA;1,20'),
          path: '/tmp/source.csv',
        ),
      ),
      exportGateway: exportGateway,
    );
    addTearDown(container.dispose);
    final controller = container.read(csvHealerControllerProvider.notifier);
    await controller.openCsv();
    controller.setExportPreset(CsvExportPreset.international);
    controller.toggleDecimalColumn(1, true);

    expect(await controller.requestExport(), CsvExportOutcome.saved);

    final output = utf8.decode(exportGateway.writes.single);
    expect(output, contains('A,1.20'));
    expect(exportGateway.writes.single.take(3), isNot([0xef, 0xbb, 0xbf]));
  });
}

ProviderContainer _container({
  required _FakeImportGateway importGateway,
  _FakeExportGateway? exportGateway,
}) {
  return ProviderContainer(
    overrides: [
      csvImportGatewayProvider.overrideWithValue(importGateway),
      if (exportGateway != null)
        csvExportGatewayProvider.overrideWithValue(exportGateway),
    ],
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

class _FakeImportGateway implements CsvImportGateway {
  _FakeImportGateway(this.source);

  CsvInputSource? source;

  @override
  Future<CsvInputSource?> selectCsv() async => source;
}

class _FakeExportGateway implements CsvExportGateway {
  _FakeExportGateway(this.target);

  final CsvExportTarget? target;
  final writes = <Uint8List>[];

  @override
  Future<CsvExportTarget?> selectTarget({required String suggestedName}) async {
    return target;
  }

  @override
  Future<void> write(CsvExportTarget target, Uint8List bytes) async {
    writes.add(bytes);
  }
}
