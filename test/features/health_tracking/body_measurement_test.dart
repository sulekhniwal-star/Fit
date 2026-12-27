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
import 'package:fitkarma/features/health_tracking/data/body_measurement_local_data_source.dart';
import 'package:fitkarma/features/health_tracking/data/local_first_body_measurement_repository.dart';
import 'package:fitkarma/features/health_tracking/domain/body_measurements/body_measurement_entry.dart';
import 'package:fitkarma/features/health_tracking/domain/body_measurements/body_measurement_validator.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_timestamp.dart';
import 'package:fitkarma/features/health_tracking/presentation/body_measurements/body_measurement_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final t0 = DateTime.utc(2026, 12, 27, 7, 30, 0);

  group('BodyMeasurement Normalization, Deterministic Calculations & Validator', () {
    test('normalizes inches to cm deterministically and computes WHR + Navy body fat', () {
      final validated = BodyMeasurementValidator.normalizeAndValidate(
        userId: 'u-1',
        unit: LengthUnit.inches,
        waist: 32.0,
        hip: 38.0,
        chest: 40.0,
        arm: 13.5,
        thigh: 22.0,
        bodyFatPercent: 18.4,
        recordedAtUtc: t0,
        nowUtc: t0,
      ).getOrThrow();

      expect(validated.waistCm, 81.28);
      expect(validated.hipCm, 96.52);
      expect(validated.chestCm, 101.6);
      expect(validated.armCm, 34.29);
      expect(validated.thighCm, 55.88);
      expect(validated.bodyFatPercent, 18.4);

      final entry = BodyMeasurementEntry(
        id: 'bm-1',
        userId: 'u-1',
        waistCm: 80.0,
        hipCm: 100.0,
        bodyFatPercent: 18.4,
        originalUnit: LengthUnit.inches,
        recordedAt: HealthTimestamp(utcTime: t0, timezoneOffsetMinutes: 330),
        updatedAt: t0,
      );
      expect(entry.waistToHipRatio, 0.8);

      // Deterministic US Navy body-fat calculations
      final maleBf1 = BodyMeasurementEntry.estimateBodyFatNavy(
        isFemale: false,
        heightCm: 178,
        waistCm: 85,
        neckCm: 38,
      );
      final maleBf2 = BodyMeasurementEntry.estimateBodyFatNavy(
        isFemale: false,
        heightCm: 178,
        waistCm: 85,
        neckCm: 38,
      );
      expect(maleBf1, isNotNull);
      expect(maleBf1, maleBf2);
      expect(maleBf1, closeTo(16.5, 0.2));

      final femaleBf = BodyMeasurementEntry.estimateBodyFatNavy(
        isFemale: true,
        heightCm: 165,
        waistCm: 72,
        neckCm: 33,
        hipCm: 96,
      );
      expect(femaleBf, isNotNull);
      expect(femaleBf, greaterThan(15.0));

      // JSON round-trip preserves UTC timestamp and timezone offset
      final roundTrip = BodyMeasurementEntry.fromJson(entry.toSyncJson());
      expect(roundTrip.recordedAt.utcTime, t0);
      expect(roundTrip.recordedAt.timezoneOffsetMinutes, 330);
      expect(roundTrip.waistCm, 80.0);
    });

    test('rejects empty inputs, out-of-range measurements, and future timestamps with FK-2001', () {
      expect(
        BodyMeasurementValidator.normalizeAndValidate(
          userId: 'u-1',
          unit: LengthUnit.cm,
          nowUtc: t0,
        ).failureOrNull,
        isA<ValidationFailure>(),
      );

      expect(
        BodyMeasurementValidator.normalizeAndValidate(
          userId: 'u-1',
          unit: LengthUnit.cm,
          waist: 10,
          nowUtc: t0,
        ).failureOrNull,
        isA<ValidationFailure>(),
      );

      expect(
        BodyMeasurementValidator.normalizeAndValidate(
          userId: 'u-1',
          unit: LengthUnit.cm,
          bodyFatPercent: 85,
          nowUtc: t0,
        ).failureOrNull,
        isA<ValidationFailure>(),
      );

      expect(
        BodyMeasurementValidator.normalizeAndValidate(
          userId: 'u-1',
          unit: LengthUnit.cm,
          waist: 80,
          recordedAtUtc: t0.add(const Duration(days: 2)),
          nowUtc: t0,
        ).failureOrNull,
        isA<ValidationFailure>(),
      );
    });
  });

  group('LocalFirstBodyMeasurementRepository', () {
    test('supports log, idempotency, edit, tombstone delete, and outbox sync', () async {
      final db = AppDatabase.forTesting();
      addTearDown(db.close);
      final queue = DriftOutboxQueue(db.syncOutboxDao, nowUtc: () => t0);
      final local = InMemoryBodyMeasurementLocalDataSource();
      addTearDown(local.dispose);
      final boundary = MockSupabaseServiceBoundary();
      final remote = SupabaseTableRemoteDataSource<BodyMeasurementEntry>(
        boundary: boundary,
        table: 'health_observations',
        fromJson: BodyMeasurementEntry.fromJson,
      );

      final repo = LocalFirstBodyMeasurementRepository(
        local: local,
        remote: remote,
        outboxQueue: queue,
        nowUtc: () => t0,
      );

      final created = (await repo.logMeasurement(
        userId: 'u-1',
        unit: LengthUnit.inches,
        waist: 32.0,
        hip: 38.0,
        chest: 40.0,
        arm: 13.5,
        thigh: 22.0,
        bodyFatPercent: 18.0,
        recordedAt: t0,
        idempotencyKey: 'idem-bm-1',
      )).getOrThrow();

      expect(created.waistCm, 81.28);
      expect(created.isSynced, isFalse);

      // Idempotency duplicate returns existing
      final dup = (await repo.logMeasurement(
        userId: 'u-1',
        unit: LengthUnit.inches,
        waist: 32.0,
        idempotencyKey: 'idem-bm-1',
      )).getOrThrow();
      expect(dup.id, created.id);

      // Sync via RepositorySyncWorker
      final worker = RepositorySyncWorker()
        ..registerHandler(
          GenericEntitySyncHandler<BodyMeasurementEntry>(
            entityType: 'health_body_measurements',
            remote: remote,
            repository: repo.syncedRepository,
          ),
        );
      final eligible = await queue.getEligibleOperations();
      expect(eligible.length, 1);
      final dispatchRes = await worker.dispatch(eligible.first);
      expect(dispatchRes.status.name, 'success');

      final synced = (await repo.getHistory('u-1')).getOrThrow();
      expect(synced.first.isSynced, isTrue);
      expect(
        (await queue.getById(eligible.first.id))?.status,
        OutboxStatus.completed,
      );

      // Edit in cm
      final edited = (await repo.updateMeasurement(
        id: created.id,
        unit: LengthUnit.cm,
        waist: 79.5,
        hip: 96.0,
        bodyFatPercent: 17.2,
      )).getOrThrow();
      expect(edited.waistCm, 79.5);
      expect(edited.bodyFatPercent, 17.2);
      expect(edited.syncVersion, 2);
      expect(edited.isSynced, isFalse);

      // Delete (tombstone)
      final delRes = await repo.deleteMeasurement(created.id);
      expect(delRes.isSuccess, isTrue);
      expect((await repo.getHistory('u-1')).getOrThrow(), isEmpty);
    });
  });

  group('BodyMeasurementScreen Widget Flow', () {
    testWidgets('validates input, logs in inches, normalizes to cm, edits, and deletes', (tester) async {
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
        initialSession: const AuthSessionSnapshot(userId: 'u-bm-widget'),
      );
      addTearDown(gateway.dispose);
      final navNotifier = AuthNavNotifier(gateway: gateway);

      final router = createRouter(
        authNotifier: navNotifier,
        initialLocation: AppRoutes.bodyMeasurements,
        bodyMeasurementsBuilder: (_) => const BodyMeasurementScreen(),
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

      expect(find.byKey(const Key('bm_empty_history')), findsOneWidget);

      // 1. Empty submit triggers validation error panel
      await tester.ensureVisible(find.byKey(const Key('bm_submit_button')));
      await tester.tap(find.byKey(const Key('bm_submit_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('bm_error_panel')), findsOneWidget);

      // 2. Switch to inches, log waist 32.0 in + hip 38.0 in + BF 18.5% -> switch to cm
      await tester.ensureVisible(find.byKey(const Key('bm_unit_in')));
      await tester.tap(find.byKey(const Key('bm_unit_in')));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const Key('bm_waist_input')), '32.0');
      await tester.enterText(find.byKey(const Key('bm_hip_input')), '38.0');
      await tester.enterText(
        find.byKey(const Key('bm_body_fat_input')),
        '18.5',
      );
      await tester.ensureVisible(find.byKey(const Key('bm_submit_button')));
      await tester.tap(find.byKey(const Key('bm_submit_button')));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(const Key('bm_unit_cm')));
      await tester.tap(find.byKey(const Key('bm_unit_cm')));
      await tester.pumpAndSettle();

      expect(find.textContaining('81.3 cm'), findsWidgets);
      expect(find.textContaining('96.5 cm'), findsWidgets);
      expect(find.text('Waist-to-Hip Ratio: 0.84'), findsOneWidget);
      expect(find.text('Pending sync'), findsOneWidget);

      // 3. Edit waist to 80.0 cm
      final editIcon = find.byIcon(Icons.edit_outlined).first;
      await tester.ensureVisible(editIcon);
      await tester.tap(editIcon);
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('bm_edit_waist_input')),
        '80.0',
      );
      await tester.tap(find.byKey(const Key('bm_edit_save')));
      await tester.pumpAndSettle();

      expect(find.textContaining('80.0 cm'), findsWidgets);

      // 4. Delete entry -> returns to empty history
      final deleteIcon = find.byIcon(Icons.delete_outline).first;
      await tester.ensureVisible(deleteIcon);
      await tester.tap(deleteIcon);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('bm_empty_history')), findsOneWidget);
    });
  });
}
