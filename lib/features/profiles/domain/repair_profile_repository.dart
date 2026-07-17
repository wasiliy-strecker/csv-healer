import 'repair_profile.dart';

abstract interface class RepairProfileRepository {
  Future<List<RepairProfile>> load();

  Future<void> save(List<RepairProfile> customProfiles);
}
