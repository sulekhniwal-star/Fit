import 'package:fitkarma/core/errors/failure.dart';
import 'package:fitkarma/core/errors/result.dart';
import 'package:fitkarma/core/services/diagnostic_event.dart';
import 'package:fitkarma/core/services/logging_service_contract.dart';
import 'package:fitkarma/core/supabase/supabase_auth_gateway.dart';
import 'package:fitkarma/core/supabase/supabase_service_boundary.dart';
import 'package:fitkarma/core/sync/sync_engine_contract.dart';
import 'package:fitkarma/features/profile/data/local_first_profile_repository.dart';
import 'package:fitkarma/features/profile/data/profile_dto.dart';
import 'package:fitkarma/features/profile/data/profile_local_store.dart';
import 'package:fitkarma/features/profile/domain/profile_validator.dart';
import 'package:fitkarma/features/profile/domain/user_profile.dart';
import 'package:flutter_test/flutter_test.dart';

class _SpySyncEngine implements SyncEngineContract {
  final List<Map<String, dynamic>> enqueued = [];

  @override
  Future<void> enqueueOutboxOperation({
    required String operationId,
    required String entityType,
    required Map<String, dynamic> payload,
  }) async {
    enqueued.add({
      'operationId': operationId,
      'entityType': entityType,
      'payload': payload,
    });
  }

  @override
  Future<void> processOutbox() async {}

  @override
  Stream<bool> get isSyncingStream => const Stream.empty();
}

class _SpyLogger implements LoggingServiceContract {
  final List<Map<String, dynamic>?> infoParams = [];
  final List<String> messages = [];

  @override
  void debug(String message, [Object? error, StackTrace? stackTrace]) {}

  @override
  void info(String message, [Map<String, dynamic>? parameters]) {
    messages.add(message);
    infoParams.add(parameters);
  }

  @override
  void warning(String message, [Object? error, StackTrace? stackTrace]) {
    messages.add(message);
  }

  @override
  void error(String message, [Object? error, StackTrace? stackTrace]) {
    messages.add(message);
  }

  @override
  void recordDiagnosticEvent(DiagnosticEvent event) {}
}

class _OfflineRemoteBoundary extends MockSupabaseServiceBoundary {
  @override
  Future<Result<T>> insertRow<T>({
    required String table,
    required Map<String, dynamic> values,
    required T Function(Map<String, dynamic> row) fromJson,
  }) async {
    return const Result.failure(NetworkFailure());
  }
}

UserProfile _validProfile({
  String userId = 'user-abc-123',
  String? displayName = 'Asha Sharma',
  int ageYears = 29,
  BiologicalSex sex = BiologicalSex.female,
  double heightCm = 162.5,
  double weightKg = 58.0,
  List<FitnessGoal> goals = const [
    FitnessGoal.fatLoss,
    FitnessGoal.metabolicHealth,
  ],
  ActivityLevel activityLevel = ActivityLevel.moderatelyActive,
  NutritionPreferences nutritionPreferences = const NutritionPreferences(
    calorieTargetKcal: 1800,
    proteinTargetG: 90,
    carbsTargetG: 200,
    fatTargetG: 55,
    fastingEnabled: true,
    allergies: ['peanut'],
    avoidedIngredients: ['refined sugar'],
  ),
  String languageCode = 'hi',
  DietaryIdentity dietaryIdentity = DietaryIdentity.vegetarian,
  NotificationPreferences notificationPreferences =
      const NotificationPreferences(
        mealReminders: true,
        hydrationReminders: true,
        workoutReminders: false,
        medicationReminders: true,
        weeklySummary: true,
        quietHoursStartHour: 22,
        quietHoursEndHour: 7,
      ),
}) {
  return UserProfile(
    userId: userId,
    displayName: displayName,
    ageYears: ageYears,
    sex: sex,
    heightCm: heightCm,
    weightKg: weightKg,
    goals: goals,
    activityLevel: activityLevel,
    nutritionPreferences: nutritionPreferences,
    languageCode: languageCode,
    dietaryIdentity: dietaryIdentity,
    notificationPreferences: notificationPreferences,
    updatedAt: DateTime.utc(2026, 11, 28, 5, 0),
  );
}

void main() {
  group('UserProfile & ProfileValidator', () {
    test('validates all documented fields and round-trips through ProfileDto', () {
      final profile = _validProfile();
      final validation = ProfileValidator.validate(profile);
      expect(validation.isSuccess, isTrue);

      final row = ProfileDto.toRow(validation.getOrThrow());
      final decoded = ProfileDto.fromRow(row, isSynced: false);

      expect(decoded, validation.getOrThrow());
      expect(decoded.ageYears, 29);
      expect(decoded.sex, BiologicalSex.female);
      expect(decoded.heightCm, 162.5);
      expect(decoded.weightKg, 58.0);
      expect(decoded.goals, [FitnessGoal.fatLoss, FitnessGoal.metabolicHealth]);
      expect(decoded.activityLevel, ActivityLevel.moderatelyActive);
      expect(decoded.nutritionPreferences.allergies, ['peanut']);
      expect(decoded.languageCode, 'hi');
      expect(decoded.dietaryIdentity, DietaryIdentity.vegetarian);
      expect(decoded.notificationPreferences.quietHoursStartHour, 22);
    });

    test('rejects invalid userId, age, height, weight, goals, language, macros, and quiet hours', () {
      final cases = <UserProfile>[
        _validProfile(userId: '  '),
        _validProfile(ageYears: 12),
        _validProfile(ageYears: 121),
        _validProfile(heightCm: 79.0),
        _validProfile(heightCm: 261.0),
        _validProfile(weightKg: 19.0),
        _validProfile(weightKg: 351.0),
        _validProfile(goals: const []),
        _validProfile(languageCode: 'fr'),
        _validProfile(
          nutritionPreferences: const NutritionPreferences(
            calorieTargetKcal: 500,
          ),
        ),
        _validProfile(
          nutritionPreferences: const NutritionPreferences(proteinTargetG: -5),
        ),
        _validProfile(
          notificationPreferences: const NotificationPreferences(
            quietHoursStartHour: 24,
          ),
        ),
      ];

      for (final invalid in cases) {
        final result = ProfileValidator.validate(invalid);
        expect(result.isFailure, isTrue);
        expect(result.failureOrNull, isA<ValidationFailure>());
        expect(result.failureOrNull!.code, FailureCodes.validation);
      }
    });
  });

  group('Sensitive-Data Handling & LocalFirstProfileRepository', () {
    test('sanitized diagnostics and repository logs never expose biometrics or PII', () async {
      final localStore = InMemoryProfileLocalStore();
      final remote = MockSupabaseServiceBoundary(
        authGateway: MockSupabaseAuthGateway(),
      );
      final syncEngine = _SpySyncEngine();
      final logger = _SpyLogger();

      final repo = LocalFirstProfileRepository(
        localStore: localStore,
        remoteBoundary: remote,
        syncEngine: syncEngine,
        logger: logger,
      );

      final profile = _validProfile();
      final saveRes = await repo.saveProfile(profile);
      expect(saveRes.isSuccess, isTrue);
      expect(saveRes.getOrThrow().isSynced, isTrue);

      final serializedLogs = logger.infoParams.toString() + logger.messages.toString();
      expect(serializedLogs.contains('Asha Sharma'), isFalse);
      expect(serializedLogs.contains('peanut'), isFalse);
      expect(serializedLogs.contains('162.5'), isFalse);
      expect(serializedLogs.contains('58.0'), isFalse);
      expect(serializedLogs.contains('user-abc-123'), isFalse);
    });

    test('saves locally and enqueues outbox even when server sync fails (offline-first)', () async {
      final localStore = InMemoryProfileLocalStore();
      final offlineRemote = _OfflineRemoteBoundary();
      final syncEngine = _SpySyncEngine();

      final repo = LocalFirstProfileRepository(
        localStore: localStore,
        remoteBoundary: offlineRemote,
        syncEngine: syncEngine,
      );

      final profile = _validProfile();
      final res = await repo.saveProfile(profile);

      expect(res.isSuccess, isTrue);
      expect(res.getOrThrow().isSynced, isFalse);
      expect(syncEngine.enqueued.length, 1);
      expect(syncEngine.enqueued.first['entityType'], 'profile');

      // Local-first read returns cached profile immediately
      final readRes = await repo.getProfile(profile.userId);
      expect(readRes.isSuccess, isTrue);
      expect(readRes.getOrThrow()?.weightKg, 58.0);
    });

    test('hydrates from server when local cache is empty and supports clearLocalProfile', () async {
      final localStore = InMemoryProfileLocalStore();
      final remote = MockSupabaseServiceBoundary();
      final profile = _validProfile();
      remote.seedTable('profiles', [ProfileDto.toRow(profile)]);

      final repo = LocalFirstProfileRepository(
        localStore: localStore,
        remoteBoundary: remote,
      );

      final hydrated = await repo.getProfile(profile.userId);
      expect(hydrated.isSuccess, isTrue);
      expect(hydrated.getOrThrow()?.dietaryIdentity, DietaryIdentity.vegetarian);
      expect(await localStore.read(profile.userId), isNotNull);

      await repo.clearLocalProfile(profile.userId);
      expect(await localStore.read(profile.userId), isNull);
    });
  });
}
