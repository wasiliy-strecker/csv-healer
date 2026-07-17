import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

import '../domain/repair_profile.dart';
import '../domain/repair_profile_repository.dart';

abstract interface class ProfileDirectoryProvider {
  Future<Directory> applicationSupportDirectory();
}

class PathProviderProfileDirectory implements ProfileDirectoryProvider {
  const PathProviderProfileDirectory();

  @override
  Future<Directory> applicationSupportDirectory() {
    return getApplicationSupportDirectory();
  }
}

class FileRepairProfileRepository implements RepairProfileRepository {
  const FileRepairProfileRepository({
    this.directoryProvider = const PathProviderProfileDirectory(),
    this.clock = DateTime.now,
  });

  static const schemaVersion = 1;
  static const fileName = 'repair_profiles.json';

  final ProfileDirectoryProvider directoryProvider;
  final DateTime Function() clock;

  @override
  Future<List<RepairProfile>> load() async {
    final directory = await directoryProvider.applicationSupportDirectory();
    final file = File(path.join(directory.path, fileName));
    final previous = File('${file.path}.previous');
    if (!await file.exists() && await previous.exists()) {
      await previous.rename(file.path);
    }
    if (!await file.exists()) return BuiltInRepairProfiles.all;
    try {
      final decoded = jsonDecode(await file.readAsString());
      if (decoded is! Map<String, Object?> ||
          decoded['schemaVersion'] != schemaVersion ||
          decoded['profiles'] is! List<Object?>) {
        throw const FormatException('Unbekanntes Profilschema.');
      }
      final custom = (decoded['profiles']! as List<Object?>)
          .map((item) {
            if (item is! Map<String, Object?>) {
              throw const FormatException('Ungültiger Profileintrag.');
            }
            return RepairProfile.fromJson(item);
          })
          .where((profile) => !profile.isBuiltIn)
          .toList(growable: false);
      return [...BuiltInRepairProfiles.all, ...custom];
    } on Object {
      await _backupCorruptFile(file);
      await save(const []);
      return BuiltInRepairProfiles.all;
    }
  }

  @override
  Future<void> save(List<RepairProfile> customProfiles) async {
    final directory = await directoryProvider.applicationSupportDirectory();
    await directory.create(recursive: true);
    final file = File(path.join(directory.path, fileName));
    final temporary = File('${file.path}.tmp');
    final previous = File('${file.path}.previous');
    final payload = const JsonEncoder.withIndent('  ').convert({
      'schemaVersion': schemaVersion,
      'profiles': customProfiles
          .where((profile) => !profile.isBuiltIn)
          .map((profile) => profile.toJson())
          .toList(),
    });
    await temporary.writeAsString(payload, flush: true);
    if (await previous.exists()) await previous.delete();
    if (await file.exists()) await file.rename(previous.path);
    try {
      await temporary.rename(file.path);
      if (await previous.exists()) await previous.delete();
    } on Object {
      if (await previous.exists() && !await file.exists()) {
        await previous.rename(file.path);
      }
      rethrow;
    }
  }

  Future<void> _backupCorruptFile(File file) async {
    if (!await file.exists()) return;
    final stamp = clock().toUtc().toIso8601String().replaceAll(':', '-');
    await file.rename('${file.path}.corrupt-$stamp');
  }
}
