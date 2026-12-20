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
import 'package:fitkarma/features/health_tracking/data/local_first_sleep_repository.dart';
import 'package:fitkarma/features/health_tracking/data/sleep_local_data_source.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_observation.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_source.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_timestamp.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_unit.dart';
import 'package:fitkarma/features/health_tracking/domain/sleep/sleep_entry.dart';
import 'package:fitkarma/features/health_tracking/domain/sleep/sleep_validator.dart';
import 'package:fitkarma/features/health_tracking/presentation/sleep/sleep_tracking_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final t0 = DateTime.utc(2026, 12, 2, 7, 0, 0);

  group('SleepEntry Overnight Boundaries & Timezones', () {
    test('resolves overnight IST (+05:30) bedtime to wake-up sleepDate', () {
      final range = SleepEntry.resolveOvernightRange(
        wakeDateLocal: DateTime(2026, 12, 2),
        bedHour: 23,
        bedMinute: 15,
        wakeHour: 6,
        wakeMinute: 45,
        timezoneOffsetMinutes: 330, // +05:30 IST
      );

      // 23:15 IST on Dec 1 == 17:45 UTC on Dec 1
      expect(range.start.utcTime, DateTime.utc(2026, 12, 1, 17, 45));
      // 06:45 IST on Dec 2 == 01:15 UTC on Dec 2
      expect(range.end.utcTime, DateTime.utc(2026, 12, 2, 1, 15));
      expect(range.duration.inMinutes, 450);

      final entry = SleepEntry(
        id: 'slp-ist',
        userId: 'u-1',
        bedtimeRange: range,
        sleep: SleepQuantity(totalMinutes: 450, deepMinutes: 90, remMinutes: 100),
        source: const HealthDataSource.manual(),
        updatedAt: t0,
      );
      expect(entry.sleepDate, DateTime.utc(2026, 12, 2));
      expect(entry.durationMinutes, 450);
    });

    test('resolves negative-offset (-05:00) overnight boundary across UTC midnight', () {
      final range = SleepEntry.resolveOvernightRange(
        wakeDateLocal: DateTime(2026, 12, 2),
        bedHour: 22,
        bedMinute: 30,
        wakeHour: 6,
        wakeMinute: 0,
        timezoneOffsetMinutes: -300, // -05:00 EST
      );

      // 22:30 EST Dec 1 == 03:30 UTC Dec 2
      expect(range.start.utcTime, DateTime.utc(2026, 12, 2, 3, 30));
      // 06:00 EST Dec 2 == 11:00 UTC Dec 2
      expect(range.end.utcTime, DateTime.utc(2026, 12, 2, 11, 0));
      expect(range.duration.inMinutes, 450);

      final entry = SleepEntry(
        id: 'slp-est',
        userId: 'u-1',
        bedtimeRange: range,
        sleep: SleepQuantity(totalMinutes: 450),
        source: const HealthDataSource.manual(),
        updatedAt: t0,
      );
      expect(entry.sleepDate, DateTime.utc(2026, 12, 2));
    });

    test('computes exact UTC duration across DST or timezone shift between bed and wake', () {
      // Bedtime: 23:00 at UTC-5 (04:00 UTC), Wake: 07:00 at UTC-4 (11:00 UTC)
      // Wall-clock looks like 8h, actual elapsed sleep is 7h (420 min).
      final bed = HealthTimestamp(
        utcTime: DateTime.utc(2026, 3, 8, 4, 0),
        timezoneOffsetMinutes: -300,
      );
      final wake = HealthTimestamp(
        utcTime: DateTime.utc(2026, 3, 8, 11, 0),
        timezoneOffsetMinutes: -240,
      );

      final validated = SleepValidator.validate(
        userId: 'u-1',
        bedtime: bed,
        wakeTime: wake,
        deepMinutes: 80,
        remMinutes: 90,
        lightMinutes: 230,
        awakeMinutes: 20,
        sleepScore: 84,
        recoveryScore: 80,
        qualityRating: 4,
        nowUtc: DateTime.utc(2026, 3, 8, 12, 0),
      ).getOrThrow();

      expect(validated.sleep.totalMinutes, 420);

      final entry = SleepEntry(
        id: 'slp-dst',
        userId: 'u-1',
        bedtimeRange: validated.bedtimeRange,
        sleep: validated.sleep,
        recoveryScore: validated.recoveryScore,
        qualityRating: validated.qualityRating,
        source: const HealthDataSource(
          origin: HealthSourceOrigin.wearableDevice,
          deviceModel: 'Ring Gen 3',
        ),
        updatedAt: DateTime.utc(2026, 3, 8, 12, 0),
      );
      final obs = entry.toHealthObservation();
      expect(obs.metricType, HealthMetricType.sleep);
      expect(obs.sleep?.totalMinutes, 420);
      expect(obs.timeRange?.start.timezoneOffsetMinutes, -300);
      expect(obs.timeRange?.end.timezoneOffsetMinutes, -240);
      expect(obs.metadata.attributes['recovery_score'], 80);
      expect(obs.metadata.attributes['quality_rating'], 4);
    });
  });

  group('SleepValidator', () {
    test('rejects invalid ranges, stage overflow, and out-of-bounds scores with FK-2001', () {
      final bed = HealthTimestamp.fromDateTime(t0);
      final earlierWake = HealthTimestamp.fromDateTime(
        t0.subtract(const Duration(hours: 1)),
      );
      expect(
        SleepValidator.validate(
          userId: 'u-1',
          bedtime: bed,
          wakeTime: earlierWake,
          nowUtc: t0,
        ).failureOrNull,
        isA<ValidationFailure>(),
      );

      final validWake = HealthTimestamp.fromDateTime(
        t0.add(const Duration(hours: 6)),
      );
      // Stages exceed 360 minutes
      expect(
        SleepValidator.validate(
          userId: 'u-1',
          bedtime: bed,
          wakeTime: validWake,
          deepMinutes: 200,
          remMinutes: 200,
          nowUtc: validWake.utcTime,
        ).failureOrNull,
        isA<ValidationFailure>(),
      );

      // Recovery score > 100
      expect(
        SleepValidator.validate(
          userId: 'u-1',
          bedtime: bed,
          wakeTime: validWake,
          recoveryScore: 105,
          nowUtc: validWake.utcTime,
        ).failureOrNull,
        isA<ValidationFailure>(),
      );

      // Quality rating > 5
      expect(
        SleepValidator.validate(
          userId: 'u-1',
          bedtime: bed,
          wakeTime: validWake,
          qualityRating: 6,
          nowUtc: validWake.utcTime,
        ).failureOrNull,
        isA<ValidationFailure>(),
      );
    });
  });

  group('LocalFirstSleepRepository', () {
    test('supports log, idempotency, edit, tombstone delete, and outbox sync', () async {
      final db = AppDatabase.forTesting();
      addTearDown(db.close);
      final queue = DriftOutboxQueue(db.syncOutboxDao, nowUtc: () => t0);
      final local = InMemorySleepLocalDataSource();
      addTearDown(local.dispose);
      final boundary = MockSupabaseServiceBoundary();
      final remote = SupabaseTableRemoteDataSource<SleepEntry>(
        boundary: boundary,
        table: 'sleep_recovery_logs',
        fromJson: SleepEntry.fromJson,
      );

      final repo = LocalFirstSleepRepository(
        local: local,
        remote: remote,
        outboxQueue: queue,
        nowUtc: () => t0,
      );

      final range = SleepEntry.resolveOvernightRange(
        wakeDateLocal: DateTime(2026, 12, 2),
        bedHour: 23,
        bedMinute: 0,
        wakeHour: 6,
        wakeMinute: 30,
        timezoneOffsetMinutes: 330,
      );

      final created = (await repo.logSleep(
        userId: 'u-1',
        bedtime: range.start,
        wakeTime: range.end,
        deepMinutes: 90,
        remMinutes: 100,
        lightMinutes: 240,
        awakeMinutes: 20,
        sleepScore: 86,
        recoveryScore: 82,
        qualityRating: 4,
        note: 'Deep rest',
        idempotencyKey: 'idem-sleep-1',
      )).getOrThrow();

      expect(created.durationMinutes, 450);
      expect(created.isSynced, isFalse);

      // Idempotency duplicate returns existing
      final dup = (await repo.logSleep(
        userId: 'u-1',
        bedtime: range.start,
        wakeTime: range.end,
        idempotencyKey: 'idem-sleep-1',
      )).getOrThrow();
      expect(dup.id, created.id);

      // Sync via worker
      final worker = RepositorySyncWorker()
        ..registerHandler(
          GenericEntitySyncHandler<SleepEntry>(
            entityType: 'sleep_recovery_logs',
            remote: remote,
            repository: repo.syncedRepository,
          ),
        );

      final eligible = await queue.getEligibleOperations();
      expect(eligible.length, 1);
      final dispatchRes = await worker.dispatch(eligible.first);
      expect(dispatchRes.status.name, 'success');

      final afterSync = (await repo.getNightlyHistory('u-1')).getOrThrow();
      expect(afterSync.first.isSynced, isTrue);
      expect(
        (await queue.getById(eligible.first.id))?.status,
        OutboxStatus.completed,
      );

      // Edit
      final updatedRange = SleepEntry.resolveOvernightRange(
        wakeDateLocal: DateTime(2026, 12, 2),
        bedHour: 22,
        bedMinute: 30,
        wakeHour: 6,
        wakeMinute: 30,
        timezoneOffsetMinutes: 330,
      );
      final edited = (await repo.updateSleep(
        id: created.id,
        bedtime: updatedRange.start,
        wakeTime: updatedRange.end,
        recoveryScore: 88,
      )).getOrThrow();
      expect(edited.durationMinutes, 480);
      expect(edited.recoveryScore, 88);
      expect(edited.syncVersion, 2);
      expect(edited.isSynced, isFalse);

      // Delete (tombstone)
      final delRes = await repo.deleteSleep(created.id);
      expect(delRes.isSuccess, isTrue);
      expect((await repo.getNightlyHistory('u-1')).getOrThrow(), isEmpty);
    });
  });

  group('SleepTrackingScreen Widget Flow', () {
    testWidgets('validates input, logs overnight sleep with stages, edits, and deletes', (tester) async {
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
        initialSession: const AuthSessionSnapshot(userId: 'u-sleep-widget'),
      );
      addTearDown(gateway.dispose);
      final navNotifier = AuthNavNotifier(gateway: gateway);

      final router = createRouter(
        authNotifier: navNotifier,
        initialLocation: AppRoutes.sleep,
        sleepBuilder: (_) => const SleepTrackingScreen(),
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

      expect(find.byKey(const Key('sleep_empty_history')), findsOneWidget);

      // 1. Invalid bedtime format triggers validation error panel
      await tester.enterText(
        find.byKey(const Key('sleep_bedtime_input')),
        'invalid',
      );
      await tester.ensureVisible(find.byKey(const Key('sleep_submit_button')));
      await tester.tap(find.byKey(const Key('sleep_submit_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sleep_error_panel')), findsOneWidget);

      // 2. Log overnight 23:15 -> 06:45 (7h 30m) with stages & readiness
      await tester.enterText(
        find.byKey(const Key('sleep_bedtime_input')),
        '23:15',
      );
      await tester.enterText(
        find.byKey(const Key('sleep_waketime_input')),
        '06:45',
      );
      await tester.enterText(find.byKey(const Key('sleep_deep_input')), '90');
      await tester.enterText(find.byKey(const Key('sleep_rem_input')), '100');
      await tester.enterText(find.byKey(const Key('sleep_score_input')), '86');
      await tester.enterText(
        find.byKey(const Key('sleep_recovery_input')),
        '82',
      );
      await tester.ensureVisible(find.byKey(const Key('sleep_quality_4')));
      await tester.tap(find.byKey(const Key('sleep_quality_4')));
      await tester.ensureVisible(find.byKey(const Key('sleep_submit_button')));
      await tester.tap(find.byKey(const Key('sleep_submit_button')));
      await tester.pumpAndSettle();

      expect(find.text('7h 30m'), findsWidgets);
      expect(find.text('Pending sync'), findsOneWidget);

      // 3. Edit entry -> 22:30 -> 06:30 (8h 0m)
      final editIcon = find.byIcon(Icons.edit_outlined).first;
      await tester.ensureVisible(editIcon);
      await tester.tap(editIcon);
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('sleep_edit_bedtime_input')),
        '22:30',
      );
      await tester.enterText(
        find.byKey(const Key('sleep_edit_waketime_input')),
        '06:30',
      );
      await tester.tap(find.byKey(const Key('sleep_edit_save')));
      await tester.pumpAndSettle();

      expect(find.text('8h 0m'), findsWidgets);

      // 4. Delete entry -> returns to empty history
      final deleteIcon = find.byIcon(Icons.delete_outline).first;
      await tester.ensureVisible(deleteIcon);
      await tester.tap(deleteIcon);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('sleep_empty_history')), findsOneWidget);
    });
  });
}
