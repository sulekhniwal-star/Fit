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
import 'package:fitkarma/features/health_tracking/data/local_first_water_repository.dart';
import 'package:fitkarma/features/health_tracking/data/water_local_data_source.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_timestamp.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_unit.dart';
import 'package:fitkarma/features/health_tracking/domain/water/water_entry.dart';
import 'package:fitkarma/features/health_tracking/domain/water/water_validator.dart';
import 'package:fitkarma/features/health_tracking/presentation/water/water_tracking_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final t0 = DateTime.utc(2026, 12, 20, 9, 0, 0);

  group('WaterValidator & DailyWaterSummary', () {
    test('normalizes L to mL and rejects invalid bounds or units with FK-2001', () {
      final litersRes = WaterValidator.validateAndNormalizeToMl(
        userId: 'u-1',
        amount: 0.75,
        unit: HealthUnit.liters,
        recordedAtUtc: t0,
        nowUtc: t0,
      );
      expect(litersRes.getOrThrow(), 750);

      expect(
        WaterValidator.validateAndNormalizeToMl(
          userId: 'u-1',
          amount: 10,
          unit: HealthUnit.kilograms,
        ).failureOrNull,
        isA<ValidationFailure>(),
      );

      expect(
        WaterValidator.validateAndNormalizeToMl(
          userId: 'u-1',
          amount: 0,
          unit: HealthUnit.milliliters,
        ).failureOrNull,
        isA<ValidationFailure>(),
      );

      expect(
        WaterValidator.validateAndNormalizeToMl(
          userId: 'u-1',
          amount: 12000,
          unit: HealthUnit.milliliters,
        ).failureOrNull,
        isA<ValidationFailure>(),
      );

      expect(
        WaterValidator.validateAndNormalizeToMl(
          userId: 'u-1',
          amount: 250,
          unit: HealthUnit.milliliters,
          recordedAtUtc: t0.add(const Duration(days: 2)),
          nowUtc: t0,
        ).failureOrNull,
        isA<ValidationFailure>(),
      );

      expect(WaterValidator.validateGoalMl(200).failureOrNull, isA<ValidationFailure>());
      expect(WaterValidator.validateGoalMl(3000).getOrThrow(), 3000);
    });

    test('aggregates daily totals, glass count, and goal progress ratio', () {
      final entries = [
        WaterEntry(
          id: 'w-1',
          userId: 'u-1',
          amountMl: 500,
          originalAmount: 500,
          originalUnit: HealthUnit.milliliters,
          recordedAt: HealthTimestamp.fromDateTime(t0),
          localDate: DateTime.utc(2026, 12, 20),
          updatedAt: t0,
        ),
        WaterEntry(
          id: 'w-2',
          userId: 'u-1',
          amountMl: 750,
          originalAmount: 0.75,
          originalUnit: HealthUnit.liters,
          recordedAt: HealthTimestamp.fromDateTime(t0),
          localDate: DateTime.utc(2026, 12, 20),
          updatedAt: t0,
        ),
      ];

      final summaries = DailyWaterSummary.aggregateByDay(entries, goalMl: 2500);
      expect(summaries.length, 1);
      expect(summaries.first.totalMl, 1250);
      expect(summaries.first.progressRatio, 0.5);
      expect(summaries.first.glassCount, 5);
    });
  });

  group('LocalFirstWaterRepository', () {
    test('supports offline log, idempotency, daily summary, tombstone delete, and sync', () async {
      final db = AppDatabase.forTesting();
      addTearDown(db.close);
      final queue = DriftOutboxQueue(db.syncOutboxDao, nowUtc: () => t0);
      final local = InMemoryWaterLocalDataSource();
      addTearDown(local.dispose);
      final boundary = MockSupabaseServiceBoundary();
      final remote = SupabaseTableRemoteDataSource<WaterEntry>(
        boundary: boundary,
        table: 'health_observations',
        fromJson: WaterEntry.fromJson,
      );

      final repo = LocalFirstWaterRepository(
        local: local,
        remote: remote,
        outboxQueue: queue,
        nowUtc: () => t0,
      );

      final e1 = (await repo.logWater(
        userId: 'u-1',
        amount: 250,
        unit: HealthUnit.milliliters,
        idempotencyKey: 'idem-wat-1',
      )).getOrThrow();
      expect(e1.isSynced, isFalse);

      // Duplicate idempotency key returns existing entry
      final dup = (await repo.logWater(
        userId: 'u-1',
        amount: 250,
        unit: HealthUnit.milliliters,
        idempotencyKey: 'idem-wat-1',
      )).getOrThrow();
      expect(dup.id, e1.id);

      final e2 = (await repo.logWater(
        userId: 'u-1',
        amount: 0.5,
        unit: HealthUnit.liters,
      )).getOrThrow();
      expect(e2.amountMl, 500);

      final daily = (await repo.getDailySummary('u-1', t0)).getOrThrow();
      expect(daily.totalMl, 750);

      // Sync via RepositorySyncWorker
      final worker = RepositorySyncWorker()
        ..registerHandler(
          GenericEntitySyncHandler<WaterEntry>(
            entityType: 'health_water',
            remote: remote,
            repository: repo.syncedRepository,
          ),
        );

      final eligible = await queue.getEligibleOperations();
      expect(eligible.length, 2);
      for (final op in eligible) {
        final dispatchRes = await worker.dispatch(op);
        expect(dispatchRes.status.name, 'success');
      }

      final syncedHistory = (await repo.getHistory('u-1')).getOrThrow();
      expect(syncedHistory.every((e) => e.isSynced), isTrue);
      expect(
        (await queue.getById(eligible.first.id))?.status,
        OutboxStatus.completed,
      );

      // Delete e1 -> tombstone removes from daily total
      final delRes = await repo.deleteWater(e1.id);
      expect(delRes.isSuccess, isTrue);
      final afterDelete = (await repo.getDailySummary('u-1', t0)).getOrThrow();
      expect(afterDelete.totalMl, 500);
    });
  });

  group('WaterTrackingScreen Widget Flow', () {
    testWidgets('quick adds, logs custom L/mL, updates goal, and deletes', (tester) async {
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
        initialSession: const AuthSessionSnapshot(userId: 'u-water-widget'),
      );
      addTearDown(gateway.dispose);
      final navNotifier = AuthNavNotifier(gateway: gateway);

      final router = createRouter(
        authNotifier: navNotifier,
        initialLocation: AppRoutes.water,
        waterBuilder: (_) => const WaterTrackingScreen(),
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

      expect(find.byKey(const Key('water_empty_history')), findsOneWidget);
      expect(find.text('0 mL / 2500 mL'), findsOneWidget);

      // 1. Invalid custom input shows FK-2001 error panel
      await tester.enterText(
        find.byKey(const Key('water_custom_input')),
        '0',
      );
      await tester.ensureVisible(find.byKey(const Key('water_submit_button')));
      await tester.tap(find.byKey(const Key('water_submit_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('water_error_panel')), findsOneWidget);

      // 2. Quick add +250 mL
      await tester.ensureVisible(find.byKey(const Key('water_quick_250')));
      await tester.tap(find.byKey(const Key('water_quick_250')));
      await tester.pumpAndSettle();

      expect(find.text('250 mL / 2500 mL'), findsOneWidget);
      expect(find.text('Pending sync'), findsOneWidget);

      // 3. Switch to L, add 0.5 L -> 0.75 L / 2.50 L, switch back to mL -> 750 mL / 2500 mL
      await tester.ensureVisible(find.byKey(const Key('water_unit_l')));
      await tester.tap(find.byKey(const Key('water_unit_l')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('water_custom_input')),
        '0.5',
      );
      await tester.ensureVisible(find.byKey(const Key('water_submit_button')));
      await tester.tap(find.byKey(const Key('water_submit_button')));
      await tester.pumpAndSettle();

      expect(find.text('0.75 L / 2.50 L'), findsOneWidget);

      await tester.ensureVisible(find.byKey(const Key('water_unit_ml')));
      await tester.tap(find.byKey(const Key('water_unit_ml')));
      await tester.pumpAndSettle();

      expect(find.text('750 mL / 2500 mL'), findsOneWidget);
      expect(find.text('3 glasses'), findsOneWidget);

      // 4. Edit goal to 3000 mL
      await tester.ensureVisible(
        find.byKey(const Key('water_edit_goal_button')),
      );
      await tester.tap(find.byKey(const Key('water_edit_goal_button')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('water_goal_dialog_input')),
        '3000',
      );
      await tester.tap(find.byKey(const Key('water_goal_dialog_save')));
      await tester.pumpAndSettle();

      expect(find.text('750 mL / 3000 mL'), findsOneWidget);

      // 5. Delete both entries -> returns to empty history
      for (var i = 0; i < 2; i++) {
        final deleteIcon = find.byIcon(Icons.delete_outline).first;
        await tester.ensureVisible(deleteIcon);
        await tester.tap(deleteIcon);
        await tester.pumpAndSettle();
      }

      expect(find.byKey(const Key('water_empty_history')), findsOneWidget);
    });
  });
}
