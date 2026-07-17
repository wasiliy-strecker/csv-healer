import 'dart:convert';

import 'package:csv_healer/csv_healer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('shows the local-first empty state', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: CsvHealerApp()));

    expect(find.text('CSV Healer'), findsOneWidget);
    expect(find.text('100 % lokal'), findsOneWidget);
    expect(find.text('CSV-Datei öffnen'), findsOneWidget);
    expect(find.textContaining('Keine Uploads'), findsOneWidget);
  });

  testWidgets('shows preview and controls on a desktop viewport', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1400, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await _pumpWithCsv(tester);

    expect(find.byKey(const Key('analysisSummary')), findsOneWidget);
    expect(find.text('Keine Probleme erkannt'), findsOneWidget);
    expect(find.textContaining('mögliche Reparatur'), findsNothing);
    expect(find.text('Vorschau'), findsOneWidget);
    expect(find.text('Erkannt als: Text'), findsOneWidget);
    expect(find.text('Erkannt als: Dezimalzahl · Komma'), findsOneWidget);
    expect(find.text('Erkannt als: Kennung'), findsOneWidget);
    expect(find.text('Prüfergebnis'), findsOneWidget);
    expect(find.text('1. Exportziel wählen'), findsOneWidget);
    expect(find.text('Keine Zahlenumwandlung nötig.'), findsOneWidget);
    expect(find.byKey(const Key('exportCsvButton')), findsOneWidget);
    expect(find.widgetWithText(CheckboxListTile, 'Datum'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows review tabs at the compact desktop size', (tester) async {
    await tester.binding.setSurfaceSize(const Size(793, 622));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await _pumpWithCsv(tester);

    expect(find.text('Keine Probleme erkannt'), findsOneWidget);
    expect(find.textContaining('mögliche Reparatur'), findsNothing);
    expect(find.byKey(const Key('compactPreviewTab')), findsOneWidget);
    expect(find.byKey(const Key('compactReviewTab')), findsOneWidget);
    expect(find.text('Prüfergebnis'), findsNothing);

    await tester.tap(find.byKey(const Key('compactReviewTab')));
    await tester.pumpAndSettle();

    expect(find.text('Prüfergebnis'), findsOneWidget);
    expect(find.text('1. Exportziel wählen'), findsOneWidget);
    expect(find.text('Keine Zahlenumwandlung nötig.'), findsOneWidget);
    expect(find.byKey(const Key('exportCsvButton')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'shows a concrete opt-in conversion after choosing International',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(793, 760));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await _pumpWithCsv(tester);
      await tester.tap(find.byKey(const Key('compactReviewTab')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('exportPreset_excelGermany')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('International').last);
      await tester.pumpAndSettle();

      expect(find.text('Betrag beim Export umwandeln'), findsOneWidget);
      expect(find.textContaining('1,23 → 1.23'), findsOneWidget);
      expect(find.widgetWithText(CheckboxListTile, 'Datum'), findsNothing);
      expect(
        find.widgetWithText(CheckboxListTile, 'Artikelnummer'),
        findsNothing,
      );
      var amountTile = tester.widget<CheckboxListTile>(
        find.byKey(const ValueKey('decimalColumn_1')),
      );
      expect(amountTile.value, isFalse);

      await tester.ensureVisible(find.byKey(const ValueKey('decimalColumn_1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('decimalColumn_1')));
      await tester.pump();

      amountTile = tester.widget<CheckboxListTile>(
        find.byKey(const ValueKey('decimalColumn_1')),
      );
      expect(amountTile.value, isTrue);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('shows a visible problem count for an invalid CSV', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(793, 622));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await _pumpWithCsv(
      tester,
      csv:
          'Name;Betrag;Ort\n'
          'Muster GmbH;12;Berlin\n'
          'Beispiel AG;8\n'
          'Test KG;19;Hamburg;extra',
    );

    expect(find.text('1 mögliches Problem erkannt'), findsOneWidget);
    expect(find.byKey(const Key('analysisSummary')), findsOneWidget);
    expect(find.textContaining('mögliche Reparatur'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('uses tabs on a narrow future-mobile viewport', (tester) async {
    await tester.binding.setSurfaceSize(const Size(430, 850));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await _pumpWithCsv(tester);

    expect(find.byKey(const Key('compactPreviewTab')), findsOneWidget);
    await tester.tap(find.byKey(const Key('showReviewTabButton')));
    await tester.pumpAndSettle();
    expect(find.text('1. Exportziel wählen'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

Future<void> _pumpWithCsv(
  WidgetTester tester, {
  String csv = 'Name;Betrag;Artikelnummer\nAnna;1,23;0012\nBob;4,56;0013',
}) async {
  final gateway = _WidgetImportGateway(csv);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [csvImportGatewayProvider.overrideWithValue(gateway)],
      child: const CsvHealerApp(),
    ),
  );
  await tester.tap(find.byKey(const Key('openCsvButton')));
  await tester.pump();
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 200)),
  );
  await tester.pump();
}

class _WidgetImportGateway implements CsvImportGateway {
  const _WidgetImportGateway(this.csv);

  final String csv;

  @override
  Future<CsvInputSource?> selectCsv() async => _WidgetSource(csv);
}

class _WidgetSource implements CsvInputSource {
  _WidgetSource(String csv) : bytes = utf8.encode(csv);

  final List<int> bytes;

  @override
  String get displayName => 'beispiel.csv';

  @override
  String? get path => '/tmp/beispiel.csv';

  @override
  int get sizeInBytes => bytes.length;

  @override
  Stream<List<int>> openRead() => Stream.value(bytes);
}
