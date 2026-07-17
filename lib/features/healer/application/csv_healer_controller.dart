import 'dart:async';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:csv_healer_core/csv_healer_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as path;

import '../data/file_selector_csv_gateways.dart';
import '../domain/csv_file_gateways.dart';
import 'csv_healer_state.dart';

enum CsvExportOutcome { cancelled, saved, requiresOriginalOverwrite, failed }

final csvImportGatewayProvider = Provider<CsvImportGateway>(
  (ref) => const FileSelectorCsvImportGateway(),
);

final csvExportGatewayProvider = Provider<CsvExportGateway>(
  (ref) => const FileSelectorCsvExportGateway(),
);

final csvHealerControllerProvider =
    NotifierProvider<CsvHealerController, CsvHealerState>(
      CsvHealerController.new,
    );

Future<CsvAnalysisResult> _analyzeCsvInBackground(
  Uint8List bytes, {
  bool? hasHeaderOverride,
}) {
  return Isolate.run(
    () => const CsvHealerEngine().analyze(
      bytes,
      hasHeaderOverride: hasHeaderOverride,
    ),
  );
}

/// Coordinates local file access with the Flutter-independent CSV engine.
class CsvHealerController extends Notifier<CsvHealerState> {
  CsvDocument? _document;
  Uint8List? _sourceBytes;
  CsvInputSource? _source;
  CsvExportTarget? _pendingOverwriteTarget;

  @override
  CsvHealerState build() => const CsvHealerState();

  Future<void> openCsv() async {
    final previous = state;
    state = state.copyWith(
      status: CsvWorkflowStatus.loading,
      errorMessage: null,
      noticeMessage: null,
    );
    try {
      final source = await ref.read(csvImportGatewayProvider).selectCsv();
      if (source == null) {
        state = previous;
        return;
      }
      final bytes = await _readAll(source.openRead());
      final result = await _analyzeCsvInBackground(bytes);
      _source = source;
      _sourceBytes = bytes;
      _document = result.document;
      _pendingOverwriteTarget = null;
      state = CsvHealerState(
        status: CsvWorkflowStatus.ready,
        fileName: source.displayName,
        fileSizeInBytes: source.sizeInBytes ?? bytes.length,
        inspection: result.inspection,
        previewRows: _preview(result.document, result.inspection),
      );
    } catch (error) {
      state = previous.copyWith(
        status: CsvWorkflowStatus.failure,
        errorMessage: _friendlyError(
          error,
          action: 'Die Datei konnte nicht geöffnet werden',
        ),
      );
    }
  }

  Future<void> setHasHeader(bool value) async {
    final bytes = _sourceBytes;
    if (bytes == null || state.isBusy) return;
    state = state.copyWith(
      status: CsvWorkflowStatus.loading,
      errorMessage: null,
      noticeMessage: null,
    );
    try {
      final result = await _analyzeCsvInBackground(
        bytes,
        hasHeaderOverride: value,
      );
      _document = result.document;
      final validSelections = state.selectedDecimalColumns
          .where(
            (index) =>
                index < result.inspection.columns.length &&
                result.inspection.columns[index].isNumericCandidate &&
                !result.inspection.columns[index].isProtected &&
                result.inspection.columns[index].detectedDecimalSeparator !=
                    state.exportOptions.decimalSeparator,
          )
          .toSet();
      state = state.copyWith(
        status: CsvWorkflowStatus.ready,
        inspection: result.inspection,
        previewRows: _preview(result.document, result.inspection),
        selectedDecimalColumns: validSelections,
      );
    } catch (error) {
      state = state.copyWith(
        status: CsvWorkflowStatus.failure,
        errorMessage: _friendlyError(
          error,
          action: 'Die Kopfzeilen-Einstellung konnte nicht angewendet werden',
        ),
      );
    }
  }

  void toggleDecimalColumn(int index, bool selected) {
    final inspection = state.inspection;
    if (inspection == null || index >= inspection.columns.length) return;
    final profile = inspection.columns[index];
    if (!profile.isNumericCandidate ||
        profile.isProtected ||
        profile.detectedDecimalSeparator ==
            state.exportOptions.decimalSeparator) {
      return;
    }
    final next = {...state.selectedDecimalColumns};
    selected ? next.add(index) : next.remove(index);
    state = state.copyWith(selectedDecimalColumns: next, noticeMessage: null);
  }

  void setExportPreset(CsvExportPreset preset) {
    final options = switch (preset) {
      CsvExportPreset.excelGermany => const CsvExportOptions(
        delimiter: CsvDelimiter.semicolon,
        includeBom: true,
        decimalSeparator: DecimalSeparator.comma,
      ),
      CsvExportPreset.international => const CsvExportOptions(
        delimiter: CsvDelimiter.comma,
        includeBom: false,
        decimalSeparator: DecimalSeparator.point,
      ),
      CsvExportPreset.custom => state.exportOptions,
    };
    state = state.copyWith(
      exportPreset: preset,
      exportOptions: options,
      selectedDecimalColumns: _validSelectionsFor(options),
      noticeMessage: null,
    );
  }

  void setCustomDelimiter(CsvDelimiter delimiter) {
    _setCustomOptions(state.exportOptions.copyWith(delimiter: delimiter));
  }

  void setCustomBom(bool includeBom) {
    _setCustomOptions(state.exportOptions.copyWith(includeBom: includeBom));
  }

  void setCustomDecimalSeparator(DecimalSeparator separator) {
    _setCustomOptions(
      state.exportOptions.copyWith(decimalSeparator: separator),
    );
  }

  Future<CsvExportOutcome> requestExport() async {
    final document = _document;
    final inspection = state.inspection;
    if (document == null || inspection == null || state.isBusy) {
      return CsvExportOutcome.failed;
    }
    state = state.copyWith(
      status: CsvWorkflowStatus.exporting,
      errorMessage: null,
      noticeMessage: null,
    );
    try {
      final target = await ref
          .read(csvExportGatewayProvider)
          .selectTarget(suggestedName: _suggestedFileName());
      if (target == null) {
        state = state.copyWith(status: CsvWorkflowStatus.ready);
        return CsvExportOutcome.cancelled;
      }
      final sourcePath = _source?.path;
      if (sourcePath != null &&
          path.equals(path.absolute(sourcePath), path.absolute(target.path))) {
        _pendingOverwriteTarget = target;
        state = state.copyWith(status: CsvWorkflowStatus.ready);
        return CsvExportOutcome.requiresOriginalOverwrite;
      }
      await _writeExport(target, document, inspection);
      return CsvExportOutcome.saved;
    } catch (error) {
      state = state.copyWith(
        status: CsvWorkflowStatus.failure,
        errorMessage: _friendlyError(
          error,
          action: 'Der Export ist fehlgeschlagen',
        ),
      );
      return CsvExportOutcome.failed;
    }
  }

  Future<CsvExportOutcome> confirmOriginalOverwrite() async {
    final target = _pendingOverwriteTarget;
    final document = _document;
    final inspection = state.inspection;
    if (target == null || document == null || inspection == null) {
      return CsvExportOutcome.failed;
    }
    _pendingOverwriteTarget = null;
    state = state.copyWith(
      status: CsvWorkflowStatus.exporting,
      errorMessage: null,
    );
    try {
      await _writeExport(target, document, inspection);
      return CsvExportOutcome.saved;
    } catch (error) {
      state = state.copyWith(
        status: CsvWorkflowStatus.failure,
        errorMessage: _friendlyError(
          error,
          action: 'Der Export ist fehlgeschlagen',
        ),
      );
      return CsvExportOutcome.failed;
    }
  }

  void cancelOriginalOverwrite() {
    _pendingOverwriteTarget = null;
  }

  void clearMessages() {
    state = state.copyWith(errorMessage: null, noticeMessage: null);
  }

  Future<void> _writeExport(
    CsvExportTarget target,
    CsvDocument document,
    CsvInspection inspection,
  ) async {
    final options = state.exportOptions;
    final columns = {...state.selectedDecimalColumns};
    final bytes = await Isolate.run(
      () => Uint8List.fromList(
        const CsvHealerEngine().export(
          document,
          inspection,
          options,
          decimalColumns: columns,
        ),
      ),
    );
    await ref.read(csvExportGatewayProvider).write(target, bytes);
    state = state.copyWith(
      status: CsvWorkflowStatus.ready,
      noticeMessage: '${target.displayName} wurde lokal gespeichert.',
    );
  }

  void _setCustomOptions(CsvExportOptions options) {
    state = state.copyWith(
      exportPreset: CsvExportPreset.custom,
      exportOptions: options,
      selectedDecimalColumns: _validSelectionsFor(options),
      noticeMessage: null,
    );
  }

  Set<int> _validSelectionsFor(CsvExportOptions options) {
    final inspection = state.inspection;
    if (inspection == null) return const {};
    return state.selectedDecimalColumns.where((index) {
      if (index >= inspection.columns.length) return false;
      final profile = inspection.columns[index];
      return profile.isNumericCandidate &&
          !profile.isProtected &&
          profile.detectedDecimalSeparator != options.decimalSeparator;
    }).toSet();
  }

  List<List<String>> _preview(CsvDocument document, CsvInspection inspection) {
    final start = inspection.hasHeader ? 1 : 0;
    return document.rows.skip(start).take(500).map(List<String>.from).toList();
  }

  Future<Uint8List> _readAll(Stream<List<int>> stream) async {
    final builder = BytesBuilder(copy: false);
    await for (final chunk in stream) {
      builder.add(chunk);
    }
    return builder.takeBytes();
  }

  String _suggestedFileName() {
    final sourceName = state.fileName ?? 'export.csv';
    final base = path.basenameWithoutExtension(sourceName);
    return '${base}_repariert.csv';
  }

  String _friendlyError(Object error, {required String action}) {
    return '$action. Bitte prüfe Dateizugriff und CSV-Format. (${error.runtimeType})';
  }
}
