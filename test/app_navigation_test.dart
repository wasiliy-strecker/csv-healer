import 'package:csv_healer/csv_healer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('uses a NavigationRail on wide desktop windows', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1400, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(const ProviderScope(child: CsvHealerApp()));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('desktopNavigationRail')), findsOneWidget);
    expect(find.byKey(const Key('compactNavigationBar')), findsNothing);
  });

  testWidgets('uses compact navigation and opens the batch workflow', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(600, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(const ProviderScope(child: CsvHealerApp()));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('compactNavigationBar')), findsOneWidget);

    await tester.tap(find.byIcon(Icons.dynamic_feed_outlined));
    await tester.pumpAndSettle();

    expect(find.text('Stapelverarbeitung'), findsOneWidget);
    expect(find.byKey(const Key('batchDropArea')), findsOneWidget);
    expect(find.byKey(const Key('selectBatchFilesButton')), findsOneWidget);
  });

  testWidgets('creates a custom profile through the adaptive UI', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(700, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repository = _MemoryProfileRepository();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          repairProfileRepositoryProvider.overrideWithValue(repository),
        ],
        child: const CsvHealerApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.tune_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('createProfileButton')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('profileNameField')),
      'Shop Export',
    );
    await tester.tap(find.byKey(const Key('saveProfileButton')));
    await tester.pumpAndSettle();

    expect(find.text('Shop Export'), findsOneWidget);
    expect(repository.customProfiles, hasLength(1));
    expect(repository.customProfiles.single.fileSuffix, '_repariert');
  });
}

class _MemoryProfileRepository implements RepairProfileRepository {
  List<RepairProfile> customProfiles = [];

  @override
  Future<List<RepairProfile>> load() async {
    return [...BuiltInRepairProfiles.all, ...customProfiles];
  }

  @override
  Future<void> save(List<RepairProfile> customProfiles) async {
    this.customProfiles = List.of(customProfiles);
  }
}
