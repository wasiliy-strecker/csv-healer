import 'package:csv_healer_core/csv_healer_core.dart';

enum CsvWorkflowStatus { idle, loading, ready, exporting, failure }

enum CsvExportPreset { excelGermany, international, custom }

extension CsvExportPresetLabel on CsvExportPreset {
  String get label => switch (this) {
    CsvExportPreset.excelGermany => 'Excel Deutschland',
    CsvExportPreset.international => 'International',
    CsvExportPreset.custom => 'Benutzerdefiniert',
  };
}

/// Immutable state for the single-file healing workflow.
class CsvHealerState {
  const CsvHealerState({
    this.status = CsvWorkflowStatus.idle,
    this.fileName,
    this.fileSizeInBytes,
    this.inspection,
    this.previewRows = const [],
    this.selectedDecimalColumns = const {},
    this.exportPreset = CsvExportPreset.excelGermany,
    this.exportOptions = const CsvExportOptions(
      delimiter: CsvDelimiter.semicolon,
      includeBom: true,
      decimalSeparator: DecimalSeparator.comma,
    ),
    this.errorMessage,
    this.noticeMessage,
  });

  final CsvWorkflowStatus status;
  final String? fileName;
  final int? fileSizeInBytes;
  final CsvInspection? inspection;
  final List<List<String>> previewRows;
  final Set<int> selectedDecimalColumns;
  final CsvExportPreset exportPreset;
  final CsvExportOptions exportOptions;
  final String? errorMessage;
  final String? noticeMessage;

  bool get hasDocument => inspection != null;
  bool get isBusy =>
      status == CsvWorkflowStatus.loading ||
      status == CsvWorkflowStatus.exporting;

  CsvHealerState copyWith({
    CsvWorkflowStatus? status,
    Object? fileName = _unset,
    Object? fileSizeInBytes = _unset,
    Object? inspection = _unset,
    List<List<String>>? previewRows,
    Set<int>? selectedDecimalColumns,
    CsvExportPreset? exportPreset,
    CsvExportOptions? exportOptions,
    Object? errorMessage = _unset,
    Object? noticeMessage = _unset,
  }) {
    return CsvHealerState(
      status: status ?? this.status,
      fileName: identical(fileName, _unset)
          ? this.fileName
          : fileName as String?,
      fileSizeInBytes: identical(fileSizeInBytes, _unset)
          ? this.fileSizeInBytes
          : fileSizeInBytes as int?,
      inspection: identical(inspection, _unset)
          ? this.inspection
          : inspection as CsvInspection?,
      previewRows: previewRows ?? this.previewRows,
      selectedDecimalColumns:
          selectedDecimalColumns ?? this.selectedDecimalColumns,
      exportPreset: exportPreset ?? this.exportPreset,
      exportOptions: exportOptions ?? this.exportOptions,
      errorMessage: identical(errorMessage, _unset)
          ? this.errorMessage
          : errorMessage as String?,
      noticeMessage: identical(noticeMessage, _unset)
          ? this.noticeMessage
          : noticeMessage as String?,
    );
  }
}

const _unset = Object();
