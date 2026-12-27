import 'package:drift/drift.dart';
import 'package:fitkarma/core/database/daos/app_settings_dao.dart';
import 'package:fitkarma/core/database/daos/nutrition_catalog_dao.dart';
import 'package:fitkarma/core/database/daos/profile_dao.dart';
import 'package:fitkarma/core/database/daos/sync_outbox_dao.dart';
import 'package:fitkarma/core/database/daos/wellness_profile_dao.dart';
import 'package:fitkarma/core/database/database_connection_factory.dart';
import 'package:fitkarma/core/database/tables/app_settings_table.dart';
import 'package:fitkarma/core/database/tables/nutrition_catalog_table.dart';
import 'package:fitkarma/core/database/tables/profiles_table.dart';
import 'package:fitkarma/core/database/tables/sync_outbox_table.dart';
import 'package:fitkarma/core/database/tables/wellness_profiles_table.dart';

part 'app_database.g.dart';

typedef MigrationStepHandler = Future<void> Function(Migrator m, int step);

/// Encrypted Drift + SQLCipher database foundation (ADR-027).
@DriftDatabase(
  tables: [
    LocalProfiles,
    LocalWellnessProfiles,
    LocalSyncOutbox,
    LocalAppSettings,
    LocalNutritionCatalogItems,
    LocalNutritionCatalogVersions,
  ],
  daos: [
    ProfileDao,
    WellnessProfileDao,
    SyncOutboxDao,
    AppSettingsDao,
    NutritionCatalogDao,
  ],
)
class AppDatabase extends _$AppDatabase {
  final int _schemaVersionOverride;
  final MigrationStepHandler? _migrationStepOverride;

  AppDatabase(
    super.executor, {
    int schemaVersion = 1,
    this._migrationStepOverride,
  }) : _schemaVersionOverride = schemaVersion;

  factory AppDatabase.forTesting({
    int schemaVersion = 1,
    MigrationStepHandler? migrationStepOverride,
  }) {
    return AppDatabase(
      DatabaseConnectionFactory.createExecutor(
        const DatabaseCipherConfig.inMemory(),
      ),
      schemaVersion: schemaVersion,
      migrationStepOverride: migrationStepOverride,
    );
  }

  factory AppDatabase.encrypted(DatabaseCipherConfig config) {
    return AppDatabase(DatabaseConnectionFactory.createExecutor(config));
  }

  @override
  int get schemaVersion => _schemaVersionOverride;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (Migrator m) async {
      await m.createAll();
    },
    onUpgrade: (Migrator m, int from, int to) async {
      for (var step = from + 1; step <= to; step++) {
        await applyMigrationStep(m, step);
      }
    },
    beforeOpen: (OpeningDetails details) async {
      await customStatement('PRAGMA foreign_keys = ON;');
    },
  );

  /// Deterministic step-by-step schema migration hook.
  Future<void> applyMigrationStep(Migrator m, int step) async {
    if (_migrationStepOverride != null) {
      await _migrationStepOverride(m, step);
      return;
    }
    switch (step) {
      case 2:
        await m.createTable(localNutritionCatalogItems);
        await m.createTable(localNutritionCatalogVersions);
    }
  }

  /// Executes [action] inside an ACID database transaction with automatic rollback.
  Future<T> runInTransaction<T>(Future<T> Function() action) {
    return transaction(action);
  }

  /// Atomically deletes all local records across all foundation tables (DPDP wipe).
  Future<void> wipeAllData() {
    return transaction(() async {
      await delete(localProfiles).go();
      await delete(localWellnessProfiles).go();
      await delete(localSyncOutbox).go();
      await delete(localAppSettings).go();
      await delete(localNutritionCatalogItems).go();
      await delete(localNutritionCatalogVersions).go();
    });
  }
}
