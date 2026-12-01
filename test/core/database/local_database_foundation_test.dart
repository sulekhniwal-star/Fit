import 'package:drift/native.dart';
import 'package:fitkarma/core/database/app_database.dart';
import 'package:fitkarma/core/database/database_connection_factory.dart';
import 'package:fitkarma/core/database/drift_local_database.dart';
import 'package:fitkarma/features/profile/data/drift_profile_local_store.dart';
import 'package:fitkarma/features/profile/domain/user_profile.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart' as raw_sqlite;

void main() {
  group('SQLCipher Configuration & Encrypted-Store Initialization', () {
    test('rejects empty encryption key and escapes quotes in PRAGMA key', () {
      expect(
        () => DatabaseConnectionFactory.buildCipherPragmas('   '),
        throwsArgumentError,
      );

      final pragmas = DatabaseConnectionFactory.buildCipherPragmas("my'secret");
      expect(pragmas, [
        "PRAGMA key = 'my''secret';",
        'PRAGMA cipher_memory_security = ON;',
        'PRAGMA foreign_keys = ON;',
      ]);
    });

    test('initializes DriftLocalDatabase in-memory with foreign keys enabled', () async {
      final appDb = AppDatabase.forTesting();
      final localDb = DriftLocalDatabase(appDb);
      addTearDown(localDb.close);

      expect(localDb.isOpen, isFalse);
      await localDb.initialize();
      expect(localDb.isOpen, isTrue);

      final fkRow = await appDb.customSelect('PRAGMA foreign_keys;').getSingle();
      expect(fkRow.data.values.first, 1);
    });
  });

  group('Foundation Tables, DAOs & DriftProfileLocalStore', () {
    test('persists UserProfile, WellnessProfile, SyncOutbox, and AppSettings', () async {
      final appDb = AppDatabase.forTesting();
      final localDb = DriftLocalDatabase(appDb);
      await localDb.initialize();
      addTearDown(localDb.close);

      final profileStore = DriftProfileLocalStore(localDb.profileDao);
      final profile = UserProfile(
        userId: 'u-drift-1',
        displayName: 'Asha',
        ageYears: 29,
        sex: BiologicalSex.female,
        heightCm: 162.0,
        weightKg: 58.0,
        goals: const [FitnessGoal.fatLoss, FitnessGoal.endurance],
        activityLevel: ActivityLevel.moderatelyActive,
        nutritionPreferences: const NutritionPreferences(
          calorieTargetKcal: 1850,
          fastingEnabled: true,
          allergies: ['peanut'],
        ),
        languageCode: 'hi',
        dietaryIdentity: DietaryIdentity.jain,
        doshaPreference: DoshaPreference.pitta,
        healthSyncEnabled: true,
        isSynced: false,
        updatedAt: DateTime.utc(2026, 11, 28, 6, 0),
      );

      await profileStore.write(profile);
      final loaded = await profileStore.read('u-drift-1');
      expect(loaded, isNotNull);
      expect(loaded!.displayName, 'Asha');
      expect(loaded.goals, [FitnessGoal.fatLoss, FitnessGoal.endurance]);
      expect(loaded.doshaPreference, DoshaPreference.pitta);
      expect(loaded.nutritionPreferences.allergies, ['peanut']);

      // AppSettingsDao
      await localDb.appSettingsDao.setValue('theme_mode', 'dark');
      expect(await localDb.appSettingsDao.getValue('theme_mode'), 'dark');

      // SyncOutboxDao idempotencyKey deduplication
      final now = DateTime.utc(2026, 11, 28, 6, 0);
      await localDb.syncOutboxDao.enqueueOperation(
        LocalSyncOutboxCompanion.insert(
          id: 'op-1',
          entityType: 'profile',
          entityId: 'u-drift-1',
          operation: 'upsert',
          payloadJson: '{"ok":true}',
          idempotencyKey: 'idem-1',
          createdAt: now,
          updatedAt: now,
        ),
      );
      await localDb.syncOutboxDao.enqueueOperation(
        LocalSyncOutboxCompanion.insert(
          id: 'op-2-dup',
          entityType: 'profile',
          entityId: 'u-drift-1',
          operation: 'upsert',
          payloadJson: '{"ok":true}',
          idempotencyKey: 'idem-1',
          createdAt: now,
          updatedAt: now,
        ),
      );
      final pending = await localDb.syncOutboxDao.getPendingOperations();
      expect(pending.length, 1);
      expect(pending.first.id, 'op-1');
    });
  });

  group('Transactions & Atomic DPDP Wipe', () {
    test('rolls back all writes on unhandled exception inside runInTransaction', () async {
      final appDb = AppDatabase.forTesting();
      final localDb = DriftLocalDatabase(appDb);
      await localDb.initialize();
      addTearDown(localDb.close);

      await expectLater(
        localDb.runInTransaction(() async {
          await localDb.appSettingsDao.setValue('tx_key', 'should_rollback');
          throw StateError('simulated crash');
        }),
        throwsStateError,
      );

      expect(await localDb.appSettingsDao.getValue('tx_key'), isNull);
    });

    test('clearAllData atomically wipes all 4 foundation tables', () async {
      final appDb = AppDatabase.forTesting();
      final localDb = DriftLocalDatabase(appDb);
      await localDb.initialize();
      addTearDown(localDb.close);

      final now = DateTime.utc(2026, 11, 28, 6, 0);
      final profileStore = DriftProfileLocalStore(localDb.profileDao);
      await profileStore.write(
        UserProfile(
          userId: 'u-wipe',
          ageYears: 30,
          sex: BiologicalSex.male,
          heightCm: 175.0,
          weightKg: 70.0,
          goals: const [FitnessGoal.maintenance],
          activityLevel: ActivityLevel.sedentary,
          updatedAt: now,
        ),
      );
      await localDb.wellnessProfileDao.upsertWellnessProfile(
        LocalWellnessProfilesCompanion.insert(
          userId: 'u-wipe',
          answersJson: '{}',
          recommendationsJson: '[]',
          updatedAt: now,
        ),
      );
      await localDb.syncOutboxDao.enqueueOperation(
        LocalSyncOutboxCompanion.insert(
          id: 'op-wipe',
          entityType: 'profile',
          entityId: 'u-wipe',
          operation: 'upsert',
          payloadJson: '{}',
          idempotencyKey: 'idem-wipe',
          createdAt: now,
          updatedAt: now,
        ),
      );
      await localDb.appSettingsDao.setValue('locale', 'en');

      await localDb.clearAllData();

      expect(await profileStore.read('u-wipe'), isNull);
      expect(
        await localDb.wellnessProfileDao.getWellnessProfileByUserId('u-wipe'),
        isNull,
      );
      expect(await localDb.syncOutboxDao.getPendingOperations(), isEmpty);
      expect(await localDb.appSettingsDao.getValue('locale'), isNull);
    });
  });

  group('Schema Versioning & Migration Framework', () {
    test('executes step-by-step onUpgrade from v1 to v3 and preserves data', () async {
      final rawDb = raw_sqlite.sqlite3.openInMemory();

      // Open at v1 and insert a setting
      final dbV1 = AppDatabase(
        NativeDatabase.opened(rawDb, closeUnderlyingOnClose: false),
        schemaVersion: 1,
      );
      await dbV1.appSettingsDao.setValue('migrated_flag', 'v1_value');
      await dbV1.close();

      // Reopen the same underlying SQLite instance at v3 with migration step tracking
      final executedSteps = <int>[];
      final dbV3 = AppDatabase(
        NativeDatabase.opened(rawDb, closeUnderlyingOnClose: true),
        schemaVersion: 3,
        migrationStepOverride: (m, step) async {
          executedSteps.add(step);
          if (step == 2) {
            await m.database.customStatement(
              'CREATE TABLE IF NOT EXISTS _migration_probe (id INTEGER PRIMARY KEY);',
            );
          }
        },
      );
      addTearDown(dbV3.close);

      expect(
        await dbV3.appSettingsDao.getValue('migrated_flag'),
        'v1_value',
      );
      expect(executedSteps, [2, 3]);
    });
  });
}
