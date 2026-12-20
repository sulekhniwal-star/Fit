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
import 'package:fitkarma/features/health_tracking/data/local_first_weight_repository.dart';
import 'package:fitkarma/features/health_tracking/data/weight_local_data_source.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_unit.dart';
import 'package:fitkarma/features/health_tracking/domain/weight/weight_entry.dart';
import 'package:fitkarma/features/health_tracking/domain/weight/weight_validator.dart';
import 'package:fitkarma/features/health_tracking/presentation/weight/weight_tracking_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final t0 = DateTime.utc(2026, 12, 1, 7, 0, 0);

  group('WeightValidator & WeightTrendSummary', () {
    test('normalizes lb to kg and rejects out-of-range or future entries with FK-2001', () {
      final okLb = WeightValidator.normalizeAndValidate(
        userId: 'u-1',
        value: 154.32358,
        unit: HealthUnit.pounds,
        recordedAtUtc: t0,
        nowUtc: t0,
      );
      expect(okLb.isSuccess, isTrue);
      expect(okLb.getOrThrow(), closeTo(70.0, 0.01));

      final badUnit = WeightValidator.normalizeAndValidate(
        userId: 'u-1',
        value: 70,
        unit: HealthUnit.bpm,
      );
      expect(badUnit.failureOrNull, isA<ValidationFailure>());

      final tooLight = WeightValidator.normalizeAndValidate(
        userId: 'u-1',
        value: 15,
        unit: HealthUnit.kilograms,
      );
      expect(tooLight.failureOrNull, isA<ValidationFailure>());

      final tooHeavy = WeightValidator.normalizeAndValidate(
        userId: 'u-1',
        value: 400,
        unit: HealthUnit.kilograms,
      );
      expect(tooHeavy.failureOrNull, isA<ValidationFailure>());

      final future = WeightValidator.normalizeAndValidate(
        userId: 'u-1',
        value: 70,
        unit: HealthUnit.kilograms,
        recordedAtUtc: t0.add(const Duration(days: 3)),
        nowUtc: t0,
      );
      expect(future.failureOrNull, isA<ValidationFailure>());
    });
  });

  group('LocalFirstWeightRepository — Duplicate Protection, CRUD, Offline & Sync', () {
    test('supports log, duplicate protection, edit, tombstone delete, and trend computation', () async {
      final db = AppDatabase.forTesting();
      addTearDown(db.close);
      final queue = DriftOutboxQueue(db.syncOutboxDao, nowUtc: () => t0);
      final local = InMemoryWeightLocalDataSource();
      addTearDown(local.dispose);
      final boundary = MockSupabaseServiceBoundary();
      final remote = SupabaseTableRemoteDataSource<WeightEntry>(
        boundary: boundary,
        table: 'health_observations',
        fromJson: WeightEntry.fromJson,
      );

      var clock = t0;
      final repo = LocalFirstWeightRepository(
        local: local,
        remote: remote,
        outboxQueue: queue,
        nowUtc: () => clock,
      );

      // 1. Log first entry in lb -> normalized to ~70 kg
      final e1 = (await repo.logWeight(
        userId: 'u-1',
        value: 154.32358,
        unit: HealthUnit.pounds,
        recordedAt: t0,
        idempotencyKey: 'idem-wt-1',
      )).getOrThrow();
      expect(e1.weightKg, closeTo(70.0, 0.01));
      expect(e1.isSynced, isFalse);

      // 2. Duplicate via same idempotencyKey returns existing idempotently
      final dupIdem = (await repo.logWeight(
        userId: 'u-1',
        value: 154.32358,
        unit: HealthUnit.pounds,
        recordedAt: t0,
        idempotencyKey: 'idem-wt-1',
      )).getOrThrow();
      expect(dupIdem.id, e1.id);

      // 3. Duplicate via matching timestamp + weight (different key) is rejected with FK-3003
      final dupTs = await repo.logWeight(
        userId: 'u-1',
        value: 70.0,
        unit: HealthUnit.kilograms,
        recordedAt: t0,
      );
      expect(dupTs.isFailure, isTrue);
      expect(dupTs.failureOrNull, isA<ConflictFailure>());

      // 4. Log second entry 1 day later -> trend computes delta
      clock = t0.add(const Duration(days: 1));
      final e2 = (await repo.logWeight(
        userId: 'u-1',
        value: 69.2,
        unit: HealthUnit.kilograms,
        recordedAt: clock,
      )).getOrThrow();

      final history1 = (await repo.getHistory('u-1')).getOrThrow();
      expect(history1.length, 2);
      final trend = WeightTrendSummary.compute(history1);
      expect(trend.latestKg, 69.2);
      expect(trend.deltaKg, closeTo(-0.8, 0.02));

      // 5. Edit e2
      final edited = (await repo.updateWeight(
        id: e2.id,
        value: 69.0,
        unit: HealthUnit.kilograms,
        note: 'Updated',
      )).getOrThrow();
      expect(edited.weightKg, 69.0);
      expect(edited.syncVersion, 2);

      // 6. Delete e1 (tombstone) -> removed from active history, outbox delete queued
      expect((await repo.deleteWeight(e1.id)).isSuccess, isTrue);
      final history2 = (await repo.getHistory('u-1')).getOrThrow();
      expect(history2.map((e) => e.id).toList(), [e2.id]);
    });

    test('works offline and syncs to server when connectivity returns', () async {
      final db = AppDatabase.forTesting();
      addTearDown(db.close);
      final queue = DriftOutboxQueue(db.syncOutboxDao, nowUtc: () => t0);
      final local = InMemoryWeightLocalDataSource();
      addTearDown(local.dispose);
      final boundary = MockSupabaseServiceBoundary();
      final remote = SupabaseTableRemoteDataSource<WeightEntry>(
        boundary: boundary,
        table: 'health_observations',
        fromJson: WeightEntry.fromJson,
      );

      final repo = LocalFirstWeightRepository(
        local: local,
        remote: remote,
        outboxQueue: queue,
        nowUtc: () => t0,
      );

      final connectivity = InMemoryConnectivityService(initialConnected: false);
      addTearDown(connectivity.dispose);

      final worker = RepositorySyncWorker()
        ..registerHandler(
          GenericEntitySyncHandler<WeightEntry>(
            entityType: 'health_weight',
            remote: remote,
            repository: repo.syncedRepository,
          ),
        );

      final entry = (await repo.logWeight(
        userId: 'u-offline',
        value: 72.5,
        unit: HealthUnit.kilograms,
      )).getOrThrow();

      expect(entry.isSynced, isFalse);
      expect((await queue.getEligibleOperations()).length, 1);

      // Reconnect -> worker pushes and acknowledges
      connectivity.setConnected(true);
      final eligible = await queue.getEligibleOperations();
      for (final op in eligible) {
        final dispatchRes = await worker.dispatch(op);
        expect(dispatchRes.status.name, 'success');
      }

      final synced = (await repo.getHistory('u-offline')).getOrThrow().first;
      expect(synced.isSynced, isTrue);
      expect(
        (await queue.getById('op_health_weight_${entry.id}_${t0.microsecondsSinceEpoch}'))
            ?.status,
        OutboxStatus.completed,
      );
    });
  });

  group('WeightTrackingScreen Widget Flow', () {
    testWidgets('validates input, logs in lb, displays normalized kg + trend, edits, and deletes', (tester) async {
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
        initialSession: const AuthSessionSnapshot(userId: 'u-widget-1'),
      );
      addTearDown(gateway.dispose);
      final navNotifier = AuthNavNotifier(gateway: gateway);

      final router = createRouter(
        authNotifier: navNotifier,
        initialLocation: AppRoutes.weight,
        weightBuilder: (_) => const WeightTrackingScreen(),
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

      expect(find.byKey(const Key('weight_empty_history')), findsOneWidget);

      // 1. Invalid weight shows FK-2001 error panel
      await tester.enterText(
        find.byKey(const Key('weight_value_input')),
        '10',
      );
      await tester.ensureVisible(find.byKey(const Key('weight_submit_button')));
      await tester.tap(find.byKey(const Key('weight_submit_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('weight_error_panel')), findsOneWidget);

      // 2. Switch to lb, log 154.3 lb -> switch back to kg -> displays 70.0 kg
      await tester.ensureVisible(find.byKey(const Key('weight_unit_lb')));
      await tester.tap(find.byKey(const Key('weight_unit_lb')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('weight_value_input')),
        '154.3',
      );
      await tester.ensureVisible(find.byKey(const Key('weight_submit_button')));
      await tester.tap(find.byKey(const Key('weight_submit_button')));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(const Key('weight_unit_kg')));
      await tester.tap(find.byKey(const Key('weight_unit_kg')));
      await tester.pumpAndSettle();

      expect(find.text('70.0 kg'), findsWidgets);
      expect(find.text('Pending sync'), findsOneWidget);

      // 3. Edit entry to 68.5 kg
      final editIcon = find.byIcon(Icons.edit_outlined).first;
      await tester.ensureVisible(editIcon);
      await tester.tap(editIcon);
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('weight_edit_dialog_input')),
        '68.5',
      );
      await tester.tap(find.byKey(const Key('weight_edit_dialog_save')));
      await tester.pumpAndSettle();

      expect(find.text('68.5 kg'), findsWidgets);

      // 4. Delete entry -> returns to empty history
      final deleteIcon = find.byIcon(Icons.delete_outline).first;
      await tester.ensureVisible(deleteIcon);
      await tester.tap(deleteIcon);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('weight_empty_history')), findsOneWidget);
    });
  });
}
