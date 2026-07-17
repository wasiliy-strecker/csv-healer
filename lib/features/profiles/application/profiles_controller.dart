import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/file_repair_profile_repository.dart';
import '../domain/repair_profile.dart';
import '../domain/repair_profile_repository.dart';

final repairProfileRepositoryProvider = Provider<RepairProfileRepository>(
  (ref) => const FileRepairProfileRepository(),
);

final profilesControllerProvider =
    AsyncNotifierProvider<ProfilesController, List<RepairProfile>>(
      ProfilesController.new,
    );

class ProfilesController extends AsyncNotifier<List<RepairProfile>> {
  @override
  Future<List<RepairProfile>> build() {
    return ref.read(repairProfileRepositoryProvider).load();
  }

  Future<void> saveProfile(RepairProfile profile) async {
    final current = state.value ?? await future;
    final custom = current.where((item) => !item.isBuiltIn).toList();
    final index = custom.indexWhere((item) => item.id == profile.id);
    if (index == -1) {
      custom.add(profile.copyWith(isBuiltIn: false));
    } else {
      custom[index] = profile.copyWith(isBuiltIn: false);
    }
    await _persist(custom);
  }

  Future<void> deleteProfile(String id) async {
    final current = state.value ?? await future;
    final custom = current
        .where((item) => !item.isBuiltIn && item.id != id)
        .toList();
    await _persist(custom);
  }

  Future<void> _persist(List<RepairProfile> custom) async {
    state = const AsyncLoading<List<RepairProfile>>();
    state = await AsyncValue.guard(() async {
      await ref.read(repairProfileRepositoryProvider).save(custom);
      return [...BuiltInRepairProfiles.all, ...custom];
    });
  }
}
