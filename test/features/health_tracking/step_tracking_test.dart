import 'package:fitkarma/app/fitkarma_app.dart';
import 'package:fitkarma/core/config/app_config.dart';
import 'package:fitkarma/core/database/app_database.dart';
import 'package:fitkarma/core/errors/failure.dart';
import 'package:fitkarma/core/errors/result.dart';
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
import 'package:fitkarma/features/health_tracking/data/local_first_step_repository.dart';
import 'package:fitkarma/features/health_tracking/data/step_local_data_source.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_observation.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_source.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_timestamp.dart';
import 'package:fitkarma/features/health_tracking/domain/steps/step_entry.dart';
import 'package:fitkarma/features/health_tracking/domain/steps/step_provider_gateway.dart';
import 'package:fitkarma/features/health_tracking/domain/steps/step_validator.dart';
import 'package:fitkarma/features/health_tracking/presentation/steps/step_controller.dart';
import 'package:fitkarma/features/health_tracking/presentation/steps/step_tracking_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _FakeStepHealthProviderGateway implements StepHealthProviderGateway {
  _FakeStepHealthProviderGateway({required this.entries});

  final List<StepEntry> entries;

  @override
  HealthSourceOrigin get providerOrigin => HealthSourceOrigin.healthConnect;

  @override
  Future<bool> isAvailable() async => true;

  @override
  Future<bool> hasPermission() async => true;

  @override
  Future<Result<List<StepEntry>>> fetchStepsForRange({
    required String userId,
    required DateTime startUtc,
    required DateTime endUtc,
  }) async {
    return Result.success(entries);
  }
}

HealthTimeRange _dayRange(DateTime utcDay) {
  final start = DateTime.utc(utcDay.year, utcDay.month, utcDay.day);
  final end = start.add(const Duration(hours: 23, minutes: 59, seconds: 59));
  return HealthTimeRange(
    start: HealthTimestamp.fromDateTime(start),
    end: HealthTimestamp.fromDateTime(end),
  );
}

void main() {
  final t0 = DateTime.utc(2026, 12, 1, 8, 0, 0);

  group('StepValidator & DailyStepSummary', () {
    test('validates bounds and rejects invalid or future entries with FK-2001', () {
      final ok = StepValidator.validate(
        userId: 'u-1',
        stepCount: 8500,
        date: t0,
        nowUtc: t0,
      );
      expect(ok.isSuccess, isTrue);
      expect(ok.getOrThrow(), 8500);

      final zero = StepValidator.validate(
        userId: 'u-1',
        stepCount: 0,
        date: t0,
        nowUtc: t0,
      );
      expect(zero.failureOrNull, isA<ValidationFailure>());

      final tooHigh = StepValidator.validate(
        userId: 'u-1',
        stepCount: 250000,
        date: t0,
        nowUtc: t0,
      );
      expect(tooHigh.failureOrNull, isA<ValidationFailure>());

      final emptyUser = StepValidator.validate(
        userId: '  ',
        stepCount: 1000,
        date: t0,
        nowUtc: t0,
      );
      expect(emptyUser.failureOrNull, isA<ValidationFailure>());

      final future = StepValidator.validate(
        userId: 'u-1',
        stepCount: 1000,
        date: t0.add(const Duration(days: 3)),
        nowUtc: t0,
      );
      expect(future.failureOrNull, isA<ValidationFailure>());
    });

    test('aggregates daily totals with source attribution and converts to HealthObservation', () {
      final entries = [
        StepEntry(
          id: 's-1',
          userId: 'u-1',
          localDate: DateTime.utc(2026, 12, 1),
          stepCount: 3000,
          timeRange: _dayRange(DateTime.utc(2026, 12, 1)),
          source: const HealthDataSource.manual(),
          updatedAt: t0,
        ),
        StepEntry(
          id: 's-2',
          userId: 'u-1',
          localDate: DateTime.utc(2026, 12, 1),
          stepCount: 6000,
          timeRange: _dayRange(DateTime.utc(2026, 12, 1)),
          source: const HealthDataSource(
            origin: HealthSourceOrigin.healthConnect,
            isOsAggregator: true,
            externalRecordId: 'hc-rec-1',
          ),
          updatedAt: t0,
        ),
        StepEntry(
          id: 's-3',
          userId: 'u-1',
          localDate: DateTime.utc(2026, 11, 30),
          stepCount: 4000,
          timeRange: _dayRange(DateTime.utc(2026, 11, 30)),
          source: const HealthDataSource.manual(),
          updatedAt: t0,
        ),
      ];

      final summaries = DailyStepSummary.aggregateByDay(entries, dailyGoal: 8000);
      expect(summaries.length, 2);
      expect(summaries.first.localDate, DateTime.utc(2026, 12, 1));
      expect(summaries.first.totalSteps, 9000);
      expect(summaries.first.progressRatio, 1.0);
      expect(summaries.first.sources, containsAll([
        HealthSourceOrigin.manual,
        HealthSourceOrigin.healthConnect,
      ]));

      expect(summaries.last.localDate, DateTime.utc(2026, 11, 30));
      expect(summaries.last.totalSteps, 4000);
      expect(summaries.last.progressRatio, 0.5);

      final obs = entries.first.toHealthObservation();
      expect(obs.metricType, HealthMetricType.steps);
      expect(obs.quantity?.value, 3000);
    });
  });

  group('LocalFirstStepRepository', () {
    test('supports manual fallback, idempotency, provider deduplication, tombstone delete, and sync', () async {
      final db = AppDatabase.forTesting();
      addTearDown(db.close);
      final queue = DriftOutboxQueue(db.syncOutboxDao, nowUtc: () => t0);
      final local = InMemoryStepLocalDataSource();
      addTearDown(local.dispose);
      final boundary = MockSupabaseServiceBoundary();
      final remote = SupabaseTableRemoteDataSource<StepEntry>(
        boundary: boundary,
        table: 'health_observations',
        fromJson: StepEntry.fromJson,
      );

      final repo = LocalFirstStepRepository(
        local: local,
        remote: remote,
        outboxQueue: queue,
        nowUtc: () => t0,
      );

      final manualRes = await repo.logManualSteps(
        userId: 'u-1',
        stepCount: 2500,
        date: t0,
        idempotencyKey: 'idem-step-1',
      );
      expect(manualRes.isSuccess, isTrue);
      final manualEntry = manualRes.getOrThrow();
      expect(manualEntry.isSynced, isFalse);

      // Duplicate idempotencyKey returns existing entry
      final dupRes = await repo.logManualSteps(
        userId: 'u-1',
        stepCount: 2500,
        date: t0,
        idempotencyKey: 'idem-step-1',
      );
      expect(dupRes.getOrThrow().id, manualEntry.id);

      // Import provider steps twice -> deduplicated by externalRecordId
      final providerBatch = [
        StepEntry(
          id: 'prov-1',
          userId: 'u-1',
          localDate: t0,
          stepCount: 5000,
          timeRange: _dayRange(t0),
          source: const HealthDataSource(
            origin: HealthSourceOrigin.healthConnect,
            isOsAggregator: true,
            externalRecordId: 'hc-101',
          ),
          updatedAt: t0,
        ),
      ];
      final imported1 = (await repo.importProviderSteps(
        userId: 'u-1',
        entries: providerBatch,
      )).getOrThrow();
      expect(imported1.length, 1);

      final imported2 = (await repo.importProviderSteps(
        userId: 'u-1',
        entries: providerBatch,
      )).getOrThrow();
      expect(imported2, isEmpty);

      final daily = (await repo.getDailySummary('u-1', t0)).getOrThrow();
      expect(daily.totalSteps, 7500);
      expect(daily.sources, containsAll([
        HealthSourceOrigin.manual,
        HealthSourceOrigin.healthConnect,
      ]));

      // Sync outbox via RepositorySyncWorker
      final worker = RepositorySyncWorker()
        ..registerHandler(
          GenericEntitySyncHandler<StepEntry>(
            entityType: 'health_steps',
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

      final syncedDaily = (await repo.getDailySummary('u-1', t0)).getOrThrow();
      expect(syncedDaily.entries.every((e) => e.isSynced), isTrue);
      expect(
        (await queue.getById(eligible.first.id))?.status,
        OutboxStatus.completed,
      );

      // Delete manual entry -> tombstone removes it from summary
      final delRes = await repo.deleteStepEntry(manualEntry.id);
      expect(delRes.isSuccess, isTrue);
      final afterDelete = (await repo.getDailySummary('u-1', t0)).getOrThrow();
      expect(afterDelete.totalSteps, 5000);
    });
  });

  group('StepTrackingScreen Widget Flow', () {
    testWidgets('validates manual fallback, displays source attribution, and imports provider steps', (tester) async {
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
        initialSession: const AuthSessionSnapshot(userId: 'u-step-widget'),
      );
      addTearDown(gateway.dispose);
      final navNotifier = AuthNavNotifier(gateway: gateway);

      final now = DateTime.now().toUtc();
      final fakeProviderGateway = _FakeStepHealthProviderGateway(
        entries: [
          StepEntry(
            id: 'hc-widget-1',
            userId: 'u-step-widget',
            localDate: now,
            stepCount: 4500,
            timeRange: _dayRange(now),
            source: const HealthDataSource(
              origin: HealthSourceOrigin.healthConnect,
              isOsAggregator: true,
              externalRecordId: 'hc-widget-ext-1',
            ),
            updatedAt: now,
          ),
        ],
      );

      final router = createRouter(
        authNotifier: navNotifier,
        initialLocation: AppRoutes.steps,
        stepsBuilder: (_) => const StepTrackingScreen(),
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
            stepProviderGatewayProvider.overrideWithValue(fakeProviderGateway),
          ],
          child: const FitKarmaApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('steps_empty_history')), findsOneWidget);
      expect(find.text('0 / 8000'), findsOneWidget);

      // 1. Invalid manual entry shows FK-2001 error panel
      await tester.enterText(
        find.byKey(const Key('steps_manual_input')),
        '0',
      );
      await tester.ensureVisible(find.byKey(const Key('steps_submit_button')));
      await tester.tap(find.byKey(const Key('steps_submit_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('steps_error_panel')), findsOneWidget);

      // 2. Log 3500 manual steps -> updates daily total & shows manual source chip
      await tester.enterText(
        find.byKey(const Key('steps_manual_input')),
        '3500',
      );
      await tester.ensureVisible(find.byKey(const Key('steps_submit_button')));
      await tester.tap(find.byKey(const Key('steps_submit_button')));
      await tester.pumpAndSettle();

      expect(find.text('3500 / 8000'), findsOneWidget);
      expect(find.byKey(const Key('steps_source_manual')), findsOneWidget);
      expect(find.text('Pending sync'), findsOneWidget);

      // 3. Sync from provider gateway -> imports 4500 steps -> total 8000 / 8000
      await tester.tap(find.byKey(const Key('steps_sync_now_button')));
      await tester.pumpAndSettle();

      expect(find.text('8000 / 8000'), findsOneWidget);
      expect(find.byKey(const Key('steps_source_healthConnect')), findsOneWidget);
    });
  });
}
