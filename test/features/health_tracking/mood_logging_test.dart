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
import 'package:fitkarma/features/health_tracking/data/local_first_mood_repository.dart';
import 'package:fitkarma/features/health_tracking/data/mood_local_data_source.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_timestamp.dart';
import 'package:fitkarma/features/health_tracking/domain/mood/mood_entry.dart';
import 'package:fitkarma/features/health_tracking/domain/mood/mood_validator.dart';
import 'package:fitkarma/features/health_tracking/presentation/mood/mood_tracking_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final t0 = DateTime.utc(2026, 12, 7, 10, 0, 0);

  group('MoodEntry Sensitive Notes & MoodValidator', () {
    test('redacts sensitive notes from toString and diagnostic summaries', () {
      const secretNote = 'Anxious about work deadline';
      final entry = MoodEntry(
        id: 'm-1',
        userId: 'u-1',
        mood: MoodLevel.low,
        note: secretNote,
        recordedAt: HealthTimestamp.fromDateTime(t0),
        updatedAt: t0,
      );

      expect(entry.toString(), isNot(contains(secretNote)));
      expect(entry.toString(), contains('[REDACTED_SENSITIVE_NOTE]'));

      final safe = entry.toSafeLogSummary();
      expect(safe['has_note'], isTrue);
      expect(safe['note_length'], secretNote.length);
      expect(safe.values.join(' '), isNot(contains(secretNote)));

      final syncJson = entry.toSyncJson();
      expect(syncJson['note_sensitive'], isTrue);
      final roundTrip = MoodEntry.fromJson(syncJson);
      expect(roundTrip.mood, MoodLevel.low);
      expect(roundTrip.note, secretNote);
    });

    test('validates mood selection, note length, and timestamp bounds with FK-2001', () {
      expect(
        MoodValidator.validate(userId: 'u-1', mood: null, nowUtc: t0).failureOrNull,
        isA<ValidationFailure>(),
      );

      expect(
        MoodValidator.validate(
          userId: 'u-1',
          mood: MoodLevel.neutral,
          note: 'a' * 1001,
          nowUtc: t0,
        ).failureOrNull,
        isA<ValidationFailure>(),
      );

      expect(
        MoodValidator.validate(
          userId: 'u-1',
          mood: MoodLevel.good,
          recordedAtUtc: t0.add(const Duration(days: 2)),
          nowUtc: t0,
        ).failureOrNull,
        isA<ValidationFailure>(),
      );

      final valid = MoodValidator.validate(
        userId: 'u-1',
        mood: MoodLevel.great,
        note: '  Energized  ',
        recordedAtUtc: t0,
        nowUtc: t0,
      ).getOrThrow();
      expect(valid.mood, MoodLevel.great);
      expect(valid.note, 'Energized');
    });
  });

  group('LocalFirstMoodRepository', () {
    test('supports local-first log, idempotency, history order, sync, and scrubbed deletion', () async {
      final db = AppDatabase.forTesting();
      addTearDown(db.close);
      final queue = DriftOutboxQueue(db.syncOutboxDao, nowUtc: () => t0);
      final local = InMemoryMoodLocalDataSource();
      addTearDown(local.dispose);
      final boundary = MockSupabaseServiceBoundary();
      final remote = SupabaseTableRemoteDataSource<MoodEntry>(
        boundary: boundary,
        table: 'health_observations',
        fromJson: MoodEntry.fromJson,
      );

      final repo = LocalFirstMoodRepository(
        local: local,
        remote: remote,
        outboxQueue: queue,
        nowUtc: () => t0,
      );

      final e1 = (await repo.logMood(
        userId: 'u-1',
        mood: MoodLevel.low,
        note: 'Sensitive reflection',
        recordedAt: t0.subtract(const Duration(hours: 2)),
        idempotencyKey: 'idem-mood-1',
      )).getOrThrow();
      expect(e1.isSynced, isFalse);

      // Duplicate idempotency key returns existing entry
      final dup = (await repo.logMood(
        userId: 'u-1',
        mood: MoodLevel.low,
        note: 'Sensitive reflection',
        idempotencyKey: 'idem-mood-1',
      )).getOrThrow();
      expect(dup.id, e1.id);

      final e2 = (await repo.logMood(
        userId: 'u-1',
        mood: MoodLevel.great,
        recordedAt: t0,
      )).getOrThrow();

      // History ordered newest first
      final history = (await repo.getHistory('u-1')).getOrThrow();
      expect(history.map((e) => e.id).toList(), [e2.id, e1.id]);

      // Sync outbox via RepositorySyncWorker
      final worker = RepositorySyncWorker()
        ..registerHandler(
          GenericEntitySyncHandler<MoodEntry>(
            entityType: 'health_mood',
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

      final synced = (await repo.getHistory('u-1')).getOrThrow();
      expect(synced.every((e) => e.isSynced), isTrue);
      expect(
        (await queue.getById(eligible.first.id))?.status,
        OutboxStatus.completed,
      );

      // Delete e1 -> tombstone scrubs sensitive note and removes from history
      final delRes = await repo.deleteMood(e1.id);
      expect(delRes.isSuccess, isTrue);

      final afterDelete = (await repo.getHistory('u-1')).getOrThrow();
      expect(afterDelete.map((e) => e.id).toList(), [e2.id]);

      final pendingAfterDel = await queue.getEligibleOperations();
      expect(pendingAfterDel.length, 1);
      expect(pendingAfterDel.first.operation, OutboxOperationType.delete);
      expect(pendingAfterDel.first.payload.containsKey('note'), isFalse);
    });
  });

  group('MoodTrackingScreen Widget Flow', () {
    testWidgets('validates mood selection, masks sensitive notes by default, toggles reveal, and deletes', (tester) async {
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
        initialSession: const AuthSessionSnapshot(userId: 'u-mood-widget'),
      );
      addTearDown(gateway.dispose);
      final navNotifier = AuthNavNotifier(gateway: gateway);

      final router = createRouter(
        authNotifier: navNotifier,
        initialLocation: AppRoutes.mood,
        moodBuilder: (_) => const MoodTrackingScreen(),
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

      expect(find.byKey(const Key('mood_empty_history')), findsOneWidget);

      // 1. Submitting without mood shows validation error panel
      await tester.ensureVisible(find.byKey(const Key('mood_submit_button')));
      await tester.tap(find.byKey(const Key('mood_submit_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('mood_error_panel')), findsOneWidget);

      // 2. Select Good mood + enter private note -> masked by default in history
      await tester.tap(find.byKey(const Key('mood_level_good')));
      await tester.pumpAndSettle();

      const privateNote = 'Felt calm after walk';
      await tester.enterText(
        find.byKey(const Key('mood_note_input')),
        privateNote,
      );
      await tester.ensureVisible(find.byKey(const Key('mood_submit_button')));
      await tester.tap(find.byKey(const Key('mood_submit_button')));
      await tester.pumpAndSettle();

      expect(find.text('Good'), findsWidgets);
      expect(find.text('Pending sync'), findsOneWidget);
      expect(find.text('•••••• (private note)'), findsOneWidget);
      expect(find.text(privateNote), findsNothing);

      // 3. Toggle note privacy -> reveals note
      await tester.ensureVisible(
        find.byKey(const Key('mood_toggle_note_privacy')),
      );
      await tester.tap(find.byKey(const Key('mood_toggle_note_privacy')));
      await tester.pumpAndSettle();
      expect(find.text(privateNote), findsOneWidget);

      // 4. Delete entry -> returns to empty history
      final deleteIcon = find.byIcon(Icons.delete_outline).first;
      await tester.ensureVisible(deleteIcon);
      await tester.tap(deleteIcon);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('mood_empty_history')), findsOneWidget);
    });
  });
}
