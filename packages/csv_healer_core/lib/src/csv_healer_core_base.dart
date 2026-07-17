import 'csv_analyzer.dart';
import 'csv_exporter.dart';
import 'models.dart';

class CsvHealerEngine {
  const CsvHealerEngine({
    this.analyzer = const CsvAnalyzer(),
    this.exporter = const CsvExporter(),
  });

  final CsvAnalyzer analyzer;
  final CsvExporter exporter;

  CsvAnalysisResult analyze(List<int> bytes, {bool? hasHeaderOverride}) {
    return analyzer.analyze(bytes, hasHeaderOverride: hasHeaderOverride);
  }

  CsvInspection inspectDocument(
    CsvDocument document, {
    bool? hasHeaderOverride,
  }) {
    return analyzer.inspectDocument(
      document,
      hasHeaderOverride: hasHeaderOverride,
    );
  }

  List<int> export(
    CsvDocument document,
    CsvInspection inspection,
    CsvExportOptions options, {
    Set<int> decimalColumns = const {},
  }) {
    return exporter.export(
      document,
      inspection,
      options,
      decimalColumns: decimalColumns,
    );
  }
}
