import 'dart:io';

import 'package:csv_healer/features/profiles/data/file_repair_profile_repository.dart';
import 'package:csv_healer/features/profiles/domain/repair_profile.dart';
import 'package:csv_healer_core/csv_healer_core.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory temporaryDirectory;
  late FileRepairProfileRepository repository;

  setUp(() async {
    temporaryDirectory = await Directory.systemTemp.createTemp(
      'csv-healer-profiles-',
    );
    repository = FileRepairProfileRepository(
      directoryProvider: _TestDirectoryProvider(temporaryDirectory),
      clock: () => DateTime.utc(2026, 7, 16, 12),
    );
  });

  tearDown(() async {
    if (await temporaryDirectory.exists()) {
      await temporaryDirectory.delete(recursive: true);
    }
  });

  test('returns built-in profiles when no storage exists', () async {
    final profiles = await repository.load();

    expect(profiles, BuiltInRepairProfiles.all);
    expect(profiles.every((profile) => profile.isBuiltIn), isTrue);
  });

  test('persists custom profiles with schema version 1', () async {
    const custom = RepairProfile(
      id: 'datev',
      name: 'DATEV Export',
      headerPolicy: HeaderPolicy.firstRow,
      delimiter: CsvDelimiter.semicolon,
      includeBom: true,
      decimalSeparator: DecimalSeparator.comma,
      autoConvertNumericColumns: true,
      fileSuffix: '_datev',
    );

    await repository.save(const [custom]);
    final loaded = await repository.load();

    expect(loaded, hasLength(3));
    final restored = loaded.last;
    expect(restored.id, custom.id);
    expect(restored.name, custom.name);
    expect(restored.headerPolicy, HeaderPolicy.firstRow);
    expect(restored.fileSuffix, '_datev');
    final file = File(
      '${temporaryDirectory.path}/${FileRepairProfileRepository.fileName}',
    );
    expect(await file.readAsString(), contains('"schemaVersion": 1'));
  });

  test('backs up corrupt JSON and restores defaults', () async {
    final file = File(
      '${temporaryDirectory.path}/${FileRepairProfileRepository.fileName}',
    );
    await file.writeAsString('{broken');

    final loaded = await repository.load();

    expect(loaded, BuiltInRepairProfiles.all);
    expect(await file.exists(), isTrue);
    final backups = temporaryDirectory.listSync().whereType<File>().where(
      (item) => item.path.contains('.corrupt-'),
    );
    expect(backups, hasLength(1));
  });

  test('recovers the previous file after an interrupted replacement', () async {
    final previous = File(
      '${temporaryDirectory.path}/${FileRepairProfileRepository.fileName}.previous',
    );
    await previous.writeAsString('{"schemaVersion":1,"profiles":[]}');

    final loaded = await repository.load();

    expect(loaded, BuiltInRepairProfiles.all);
    expect(
      File(
        '${temporaryDirectory.path}/${FileRepairProfileRepository.fileName}',
      ).existsSync(),
      isTrue,
    );
  });

  test('rejects unsafe output suffixes', () {
    expect(RepairProfile.isValidFileSuffix('_repariert'), isTrue);
    expect(RepairProfile.isValidFileSuffix(''), isFalse);
    expect(RepairProfile.isValidFileSuffix('../export'), isFalse);
    expect(RepairProfile.isValidFileSuffix('a/b'), isFalse);
  });
}

class _TestDirectoryProvider implements ProfileDirectoryProvider {
  const _TestDirectoryProvider(this.directory);

  final Directory directory;

  @override
  Future<Directory> applicationSupportDirectory() async => directory;
}
