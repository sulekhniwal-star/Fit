// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'wellness_profile_dao.dart';

// ignore_for_file: type=lint
mixin _$WellnessProfileDaoMixin on DatabaseAccessor<AppDatabase> {
  $LocalWellnessProfilesTable get localWellnessProfiles =>
      attachedDatabase.localWellnessProfiles;
  WellnessProfileDaoManager get managers => WellnessProfileDaoManager(this);
}

class WellnessProfileDaoManager {
  final _$WellnessProfileDaoMixin _db;
  WellnessProfileDaoManager(this._db);
  $$LocalWellnessProfilesTableTableManager get localWellnessProfiles =>
      $$LocalWellnessProfilesTableTableManager(
        _db.attachedDatabase,
        _db.localWellnessProfiles,
      );
}
