import 'package:drift/drift.dart';
import 'package:fitkarma/core/database/app_database.dart';
import 'package:fitkarma/core/database/tables/wellness_profiles_table.dart';

part 'wellness_profile_dao.g.dart';

@DriftAccessor(tables: [LocalWellnessProfiles])
class WellnessProfileDao extends DatabaseAccessor<AppDatabase>
    with _$WellnessProfileDaoMixin {
  WellnessProfileDao(super.attachedDatabase);

  Future<LocalWellnessProfile?> getWellnessProfileByUserId(String userId) {
    return (select(
      localWellnessProfiles,
    )..where((t) => t.userId.equals(userId))).getSingleOrNull();
  }

  Stream<LocalWellnessProfile?> watchWellnessProfileByUserId(String userId) {
    return (select(
      localWellnessProfiles,
    )..where((t) => t.userId.equals(userId))).watchSingleOrNull();
  }

  Future<void> upsertWellnessProfile(LocalWellnessProfilesCompanion entry) {
    return into(localWellnessProfiles).insertOnConflictUpdate(entry);
  }

  Future<int> deleteWellnessProfileByUserId(String userId) {
    return (delete(
      localWellnessProfiles,
    )..where((t) => t.userId.equals(userId))).go();
  }
}
