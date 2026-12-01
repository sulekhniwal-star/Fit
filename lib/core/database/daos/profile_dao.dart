import 'package:drift/drift.dart';
import 'package:fitkarma/core/database/app_database.dart';
import 'package:fitkarma/core/database/tables/profiles_table.dart';

part 'profile_dao.g.dart';

@DriftAccessor(tables: [LocalProfiles])
class ProfileDao extends DatabaseAccessor<AppDatabase> with _$ProfileDaoMixin {
  ProfileDao(super.attachedDatabase);

  Future<LocalProfile?> getProfileByUserId(String userId) {
    return (select(localProfiles)..where((t) => t.userId.equals(userId)))
        .getSingleOrNull();
  }

  Stream<LocalProfile?> watchProfileByUserId(String userId) {
    return (select(localProfiles)..where((t) => t.userId.equals(userId)))
        .watchSingleOrNull();
  }

  Future<void> upsertProfile(LocalProfilesCompanion entry) {
    return into(localProfiles).insertOnConflictUpdate(entry);
  }

  Future<int> deleteProfileByUserId(String userId) {
    return (delete(localProfiles)..where((t) => t.userId.equals(userId))).go();
  }
}
