import 'package:drift/drift.dart';
import 'package:fitkarma/core/database/app_database.dart';
import 'package:fitkarma/core/database/tables/app_settings_table.dart';

part 'app_settings_dao.g.dart';

@DriftAccessor(tables: [LocalAppSettings])
class AppSettingsDao extends DatabaseAccessor<AppDatabase>
    with _$AppSettingsDaoMixin {
  AppSettingsDao(super.attachedDatabase);

  Future<String?> getValue(String key) async {
    final row = await (select(
      localAppSettings,
    )..where((t) => t.key.equals(key))).getSingleOrNull();
    return row?.value;
  }

  Future<void> setValue(String key, String value) {
    return into(localAppSettings).insertOnConflictUpdate(
      LocalAppSettingsCompanion(
        key: Value(key),
        value: Value(value),
        updatedAt: Value(DateTime.now().toUtc()),
      ),
    );
  }

  Future<int> deleteKey(String key) {
    return (delete(localAppSettings)..where((t) => t.key.equals(key))).go();
  }
}
