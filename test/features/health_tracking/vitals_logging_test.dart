import 'package:fitkarma/app/fitkarma_app.dart';
import 'package:fitkarma/core/config/app_config.dart';
import 'package:fitkarma/core/database/app_database.dart';
import 'package:fitkarma/core/errors/failure.dart';
import 'package:fitkarma/core/providers/app_providers.dart';
import 'package:fitkarma/core/routing/app_router.dart';
import 'package:fitkarma/core/routing/app_routes.dart';
import 'package:fitkarma/core/routing/auth_nav_state.dart';
import 'package:fitkarma/core/supabase/supabase_auth_gateway.dart';
import 'package:fitkarma/core/supabase/supabase_service_boundary.dart';
import 'package:fitkarma/core/sync/connectivity_service.dart';
import 'package:fitkarma/core/sync/drift_outbox_queue.dart';
import 'package:fitkarma/core/sync/outbox_models.dart';
import 'package:fitkarma/core/sync/repository/repository_sync_worker.dart';
import 'package:fitkarma/core/sync/repository/sync_data_sources.dart';
import 'package:fitkarma/core/sync/sync_providers.dart';
import 'package:fitkarma/features/health_tracking/data/encrypted_vitals_local_data_source.dart';
import 'package:fitkarma/features/health_tracking/data/local_first_vitals_repository.dart';
import 'package:fitkarma/features/health_tracking/data/medication_local_cipher.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_observation.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_source.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_timestamp.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_unit.dart';
import 'package:fitkarma/features/health_tracking/domain/vitals/vitals_entry.dart';
import 'package:fitkarma/features/health_tracking/domain/vitals/vitals_validator.dart';
import 'package:fitkarma/features/health_tracking/presentation/vitals/vitals_tracking_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final t0 = DateTime.utc(2026, 12, 27, 9, 0, 0);

  group('Vitals Validation, Normalization, Redaction & Encryption', () {
    test('validates BP and Glucose bounds, normalizes mmol/L, and redacts logs', () {
      expect(
        VitalsValidator.validateBloodPressure(
          userId: 'u-1',
          systolicMmHg: 80,
          diastolicMmHg: 120,
          nowUtc: t0,
        ).failureOrNull,
        isA<ValidationFailure>(),
      );

      expect(
        VitalsValidator.validateBloodPressure(
          userId: 'u-1',
          systolicMmHg: 120,
          diastolicMmHg: 80,
          pulseBpm: 300,
          nowUtc: t0,
        ).failureOrNull,
        isA<ValidationFailure>(),
      );

      final gluRes = VitalsValidator.validateGlucose(
        userId: 'u-1',
        value: 5.5,
        unit: HealthUnit.mmolPerL,
        mealContext: GlucoseMealContext.fasting,
        nowUtc: t0,
      ).getOrThrow();
      expect(gluRes.mgPerDl, closeTo(99.1, 0.2));

      expect(
        VitalsValidator.validateGlucose(
          userId: 'u-1',
          value: 5,
          unit: HealthUnit.kilograms,
          nowUtc: t0,
        ).failureOrNull,
        isA<ValidationFailure>(),
      );

      final bpEntry = BloodPressureEntry(
        id: 'bp-1',
        userId: 'u-1',
        bloodPressure: BloodPressureQuantity(
          systolicMmHg: 122,
          diastolicMmHg: 78,
        ),
        pulseBpm: 70,
        recordedAt: HealthTimestamp.fromDateTime(t0),
        source: const HealthDataSource(
          origin: HealthSourceOrigin.bleDevice,
          deviceModel: 'Omron BLE',
        ),
        note: 'Private BP note',
        updatedAt: t0,
      );
      expect(bpEntry.toString(), isNot(contains('122')));
      expect(bpEntry.toString(), isNot(contains('Private BP note')));
      expect(bpEntry.toHealthObservation().metricType, HealthMetricType.bloodPressure);
    });

    test('encrypts vitals locally so raw cache never exposes readings', () async {
      final cipher = KeyedStreamMedicationCipher.fromPassphrase('vitals-secret');
      final bpLocal = EncryptedJsonLocalDataSource<BloodPressureEntry>(
        cipher: cipher,
        fromJson: BloodPressureEntry.fromJson,
        withSync: (e, isSynced, lastSyncedAt) =>
            e.copyWith(isSynced: isSynced, lastSyncedAt: lastSyncedAt),
      );
      addTearDown(bpLocal.dispose);

      final entry = BloodPressureEntry(
        id: 'bp-enc-1',
        userId: 'u-1',
        bloodPressure: BloodPressureQuantity(
          systolicMmHg: 135,
          diastolicMmHg: 85,
        ),
        recordedAt: HealthTimestamp.fromDateTime(t0),
        source: const HealthDataSource.manual(),
        note: 'Morning cuff reading',
        updatedAt: t0,
      );
      await bpLocal.upsertLocal(entry, isSynced: false);

      final raw = bpLocal.rawEncryptedPayload('bp-enc-1');
      expect(raw, startsWith('v1:'));
      expect(raw, isNot(contains('135')));
      expect(raw, isNot(contains('Morning cuff reading')));

      final decrypted = await bpLocal.getById('bp-enc-1');
      expect(decrypted?.bloodPressure.systolicMmHg, 135);
    });
  });

  group('LocalFirstVitalsRepository Offline, Edit, Delete & Sync', () {
    test('supports offline logging, source attribution, edit, sync, and scrubbed deletion', () async {
      final db = AppDatabase.forTesting();
      addTearDown(db.close);
      final queue = DriftOutboxQueue(db.syncOutboxDao, nowUtc: () => t0);
      final cipher = KeyedStreamMedicationCipher.fromPassphrase('repo-vitals');

      final bpLocal = EncryptedJsonLocalDataSource<BloodPressureEntry>(
        cipher: cipher,
        fromJson: BloodPressureEntry.fromJson,
        withSync: (e, isSynced, lastSyncedAt) =>
            e.copyWith(isSynced: isSynced, lastSyncedAt: lastSyncedAt),
      );
      final gluLocal = EncryptedJsonLocalDataSource<GlucoseEntry>(
        cipher: cipher,
        fromJson: GlucoseEntry.fromJson,
        withSync: (e, isSynced, lastSyncedAt) =>
            e.copyWith(isSynced: isSynced, lastSyncedAt: lastSyncedAt),
      );
      addTearDown(bpLocal.dispose);
      addTearDown(gluLocal.dispose);

      final boundary = MockSupabaseServiceBoundary();
      final bpRemote = SupabaseTableRemoteDataSource<BloodPressureEntry>(
        boundary: boundary,
        table: 'health_observations',
        fromJson: BloodPressureEntry.fromJson,
      );
      final gluRemote = SupabaseTableRemoteDataSource<GlucoseEntry>(
        boundary: boundary,
        table: 'health_observations',
        fromJson: GlucoseEntry.fromJson,
      );

      final repo = LocalFirstVitalsRepository(
        bpLocal: bpLocal,
        bpRemote: bpRemote,
        glucoseLocal: gluLocal,
        glucoseRemote: gluRemote,
        outboxQueue: queue,
        nowUtc: () => t0,
      );

      final bp = (await repo.logBloodPressure(
        userId: 'u-1',
        systolicMmHg: 118,
        diastolicMmHg: 76,
        pulseBpm: 68,
        source: const HealthDataSource(
          origin: HealthSourceOrigin.bleDevice,
          deviceModel: 'Cuff-1',
        ),
        note: 'Seated',
        idempotencyKey: 'idem-bp-1',
      )).getOrThrow();

      final glu = (await repo.logGlucose(
        userId: 'u-1',
        value: 5.5,
        unit: HealthUnit.mmolPerL,
        mealContext: GlucoseMealContext.fasting,
        source: const HealthDataSource(
          origin: HealthSourceOrigin.cgmSensor,
          externalRecordId: 'cgm-1',
        ),
        idempotencyKey: 'idem-glu-1',
      )).getOrThrow();

      expect(bp.isSynced, isFalse);
      expect(glu.isSynced, isFalse);
      expect(glu.source.origin, HealthSourceOrigin.cgmSensor);

      // Sync both via RepositorySyncWorker
      final worker = RepositorySyncWorker()
        ..registerHandler(
          GenericEntitySyncHandler<BloodPressureEntry>(
            entityType: 'health_blood_pressure',
            remote: bpRemote,
            repository: repo.bpSyncedRepository,
          ),
        )
        ..registerHandler(
          GenericEntitySyncHandler<GlucoseEntry>(
            entityType: 'health_glucose',
            remote: gluRemote,
            repository: repo.glucoseSyncedRepository,
          ),
        );

      for (final op in await queue.getEligibleOperations()) {
        final dispatchRes = await worker.dispatch(op);
        expect(dispatchRes.status.name, 'success');
      }

      expect(
        (await repo.getBloodPressureHistory('u-1')).getOrThrow().first.isSynced,
        isTrue,
      );
      expect(
        (await repo.getGlucoseHistory('u-1')).getOrThrow().first.isSynced,
        isTrue,
      );

      // Edit BP & Glucose
      final editedBp = (await repo.updateBloodPressure(
        id: bp.id,
        systolicMmHg: 120,
        diastolicMmHg: 80,
      )).getOrThrow();
      expect(editedBp.syncVersion, 2);

      final editedGlu = (await repo.updateGlucose(
        id: glu.id,
        value: 105,
        unit: HealthUnit.mgPerDl,
      )).getOrThrow();
      expect(editedGlu.glucose.mgPerDl, 105.0);

      // Delete both -> scrubbed outbox tombstones & empty history
      await repo.deleteBloodPressure(bp.id);
      await repo.deleteGlucose(glu.id);

      expect((await repo.getBloodPressureHistory('u-1')).getOrThrow(), isEmpty);
      expect((await repo.getGlucoseHistory('u-1')).getOrThrow(), isEmpty);

      final ops = await queue.getEligibleOperations();
      final delBp = ops.firstWhere(
        (o) =>
            o.entityType == 'health_blood_pressure' &&
            o.operation == OutboxOperationType.delete,
      );
      expect(delBp.payload['systolic_mmhg'], 0.0);
      expect(delBp.payload.containsKey('note'), isFalse);
    });
  });

  group('VitalsTrackingScreen Widget Flow', () {
    testWidgets('shows disclaimer, validates BP & glucose, converts units, and deletes', (tester) async {
      const testConfig = AppConfig(
        environment: AppEnvironment.development,
        supabaseUrl: 'https://placeholder.supabase.co',
        supabaseAnonKey: 'placeholder-anon-key',
      );
      final db = AppDatabase.forTesting();
      addTearDown(db.close);
      final queue = DriftOutboxQueue(db.syncOutboxDao);
      final connectivity = InMemoryConnectivityService(initialConnected: true);
      addTearDown(connectivity.dispose);

      final gateway = MockSupabaseAuthGateway(
        initialSession: const AuthSessionSnapshot(userId: 'u-vitals-widget'),
      );
      addTearDown(gateway.dispose);
      final navNotifier = AuthNavNotifier(gateway: gateway);

      final router = createRouter(
        authNotifier: navNotifier,
        initialLocation: AppRoutes.vitals,
        vitalsBuilder: (_) => const VitalsTrackingScreen(),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appConfigProvider.overrideWithValue(testConfig),
            supabaseAuthGatewayProvider.overrideWithValue(gateway),
            authNavNotifierProvider.overrideWith((ref) => navNotifier),
            outboxQueueProvider.overrideWithValue(queue),
            syncWorkerProvider.overrideWithValue(RepositorySyncWorker()),
            connectivityServiceProvider.overrideWithValue(connectivity),
            appRouterProvider.overrideWithValue(router),
          ],
          child: const FitKarmaApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('vitals_disclaimer_card')), findsOneWidget);
      expect(find.byKey(const Key('vitals_bp_empty')), findsOneWidget);
      expect(find.byKey(const Key('vitals_glu_empty')), findsOneWidget);

      // 1. Invalid BP (80/120) shows error panel
      await tester.enterText(find.byKey(const Key('vitals_bp_sys_input')), '80');
      await tester.enterText(find.byKey(const Key('vitals_bp_dia_input')), '120');
      await tester.ensureVisible(
        find.byKey(const Key('vitals_bp_submit_button')),
      );
      await tester.tap(find.byKey(const Key('vitals_bp_submit_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('vitals_bp_error_panel')), findsOneWidget);

      // 2. Valid BP 120/80
      await tester.enterText(find.byKey(const Key('vitals_bp_sys_input')), '120');
      await tester.enterText(find.byKey(const Key('vitals_bp_dia_input')), '80');
      await tester.ensureVisible(
        find.byKey(const Key('vitals_bp_submit_button')),
      );
      await tester.tap(find.byKey(const Key('vitals_bp_submit_button')));
      await tester.pumpAndSettle();
      expect(find.text('120/80 mmHg'), findsOneWidget);

      // 3. Log Glucose in mmol/L (5.5) with fasting -> convert to mg/dL (99.1)
      await tester.ensureVisible(
        find.byKey(const Key('vitals_glu_unit_mmoll')),
      );
      await tester.tap(find.byKey(const Key('vitals_glu_unit_mmoll')));
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const Key('vitals_glu_ctx_fasting')),
      );
      await tester.tap(find.byKey(const Key('vitals_glu_ctx_fasting')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('vitals_glu_value_input')),
        '5.5',
      );
      await tester.ensureVisible(
        find.byKey(const Key('vitals_glu_submit_button')),
      );
      await tester.tap(find.byKey(const Key('vitals_glu_submit_button')));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(const Key('vitals_glu_unit_mgdl')));
      await tester.tap(find.byKey(const Key('vitals_glu_unit_mgdl')));
      await tester.pumpAndSettle();
      expect(find.text('99.1 mg/dL'), findsOneWidget);

      // 4. Delete both entries
      for (var i = 0; i < 2; i++) {
        final deleteIcon = find.byIcon(Icons.delete_outline).first;
        await tester.ensureVisible(deleteIcon);
        await tester.tap(deleteIcon);
        await tester.pumpAndSettle();
      }

      expect(find.byKey(const Key('vitals_bp_empty')), findsOneWidget);
      expect(find.byKey(const Key('vitals_glu_empty')), findsOneWidget);
    });
  });
}
