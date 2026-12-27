import 'package:fitkarma/app/fitkarma_app.dart';
import 'package:fitkarma/core/config/app_config.dart';
import 'package:fitkarma/core/database/app_database.dart';
import 'package:fitkarma/core/errors/failure.dart';
import 'package:fitkarma/core/providers/app_providers.dart';
import 'package:fitkarma/core/routing/app_router.dart';
import 'package:fitkarma/core/routing/app_routes.dart';
import 'package:fitkarma/core/routing/auth_nav_state.dart';
import 'package:fitkarma/core/services/notification_gateway.dart';
import 'package:fitkarma/core/supabase/supabase_auth_gateway.dart';
import 'package:fitkarma/core/supabase/supabase_service_boundary.dart';
import 'package:fitkarma/core/sync/connectivity_service.dart';
import 'package:fitkarma/core/sync/drift_outbox_queue.dart';
import 'package:fitkarma/core/sync/repository/repository_sync_worker.dart';
import 'package:fitkarma/core/sync/repository/sync_data_sources.dart';
import 'package:fitkarma/core/sync/sync_providers.dart';
import 'package:fitkarma/features/health_tracking/data/habit_local_data_source.dart';
import 'package:fitkarma/features/health_tracking/data/local_first_habit_repository.dart';
import 'package:fitkarma/features/health_tracking/domain/habits/habit_entity.dart';
import 'package:fitkarma/features/health_tracking/domain/habits/habit_validator.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_timestamp.dart';
import 'package:fitkarma/features/health_tracking/presentation/habits/habit_tracking_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final t0 = DateTime.utc(2026, 12, 27, 8, 0, 0);

  group('HabitEntity Streaks & HabitValidator', () {
    test('computes deterministic non-spammy streaks and handles same-day duplicates', () {
      final today = DateTime.utc(2026, 12, 27);
      final yesterday = DateTime.utc(2026, 12, 26);
      final twoDaysAgo = DateTime.utc(2026, 12, 25);

      final habit = HabitEntity(
        id: 'hab-1',
        userId: 'u-1',
        title: 'Meditation',
        checkIns: [
          HabitCheckIn(
            id: 'c-1',
            habitId: 'hab-1',
            localDate: yesterday,
            completedValue: 1,
            completedAt: HealthTimestamp.fromDateTime(yesterday),
          ),
          HabitCheckIn(
            id: 'c-2',
            habitId: 'hab-1',
            localDate: twoDaysAgo,
            completedValue: 1,
            completedAt: HealthTimestamp.fromDateTime(twoDaysAgo),
          ),
        ],
        updatedAt: t0,
      );

      // Active streak preserved through yesterday before today's check-in
      final beforeToday = habit.computeStreaks(referenceLocalDate: today);
      expect(beforeToday.currentStreak, 2);
      expect(beforeToday.longestStreak, 2);
      expect(beforeToday.isCompletedToday, isFalse);

      // Check in today -> streak becomes 3
      final withToday = habit.copyWith(
        checkIns: [
          HabitCheckIn(
            id: 'c-3',
            habitId: 'hab-1',
            localDate: today,
            completedValue: 1,
            completedAt: HealthTimestamp.fromDateTime(today),
          ),
          ...habit.checkIns,
        ],
      );
      final afterToday = withToday.computeStreaks(referenceLocalDate: today);
      expect(afterToday.currentStreak, 3);
      expect(afterToday.totalCheckIns, 3);
      expect(afterToday.isCompletedToday, isTrue);
    });

    test('validates title, target, and reminder time with FK-2001', () {
      expect(
        HabitValidator.validate(
          userId: 'u-1',
          title: '  ',
          targetValue: 1,
          targetUnit: 'session',
        ).failureOrNull,
        isA<ValidationFailure>(),
      );

      expect(
        HabitValidator.validate(
          userId: 'u-1',
          title: 'Walk',
          targetValue: 0,
          targetUnit: 'km',
        ).failureOrNull,
        isA<ValidationFailure>(),
      );

      expect(
        HabitValidator.validate(
          userId: 'u-1',
          title: 'Walk',
          targetValue: 2,
          targetUnit: 'km',
          reminderHour: 25,
          reminderMinute: 0,
        ).failureOrNull,
        isA<ValidationFailure>(),
      );
    });
  });

  group('LocalFirstHabitRepository', () {
    test('supports offline CRUD, idempotent check-ins, archive, reminders, and sync', () async {
      final db = AppDatabase.forTesting();
      addTearDown(db.close);
      final queue = DriftOutboxQueue(db.syncOutboxDao, nowUtc: () => t0);
      final local = InMemoryHabitLocalDataSource();
      addTearDown(local.dispose);
      final notifications = InMemoryNotificationGateway();
      final boundary = MockSupabaseServiceBoundary();
      final remote = SupabaseTableRemoteDataSource<HabitEntity>(
        boundary: boundary,
        table: 'habits',
        fromJson: HabitEntity.fromJson,
      );

      final repo = LocalFirstHabitRepository(
        local: local,
        remote: remote,
        outboxQueue: queue,
        notificationGateway: notifications,
        nowUtc: () => t0,
      );

      final created = (await repo.createHabit(
        userId: 'u-1',
        title: 'Morning Walk',
        frequency: HabitFrequency.daily,
        targetValue: 30,
        targetUnit: 'min',
        reminderHour: 7,
        reminderMinute: 30,
        idempotencyKey: 'idem-hab-1',
      )).getOrThrow();
      expect(created.isSynced, isFalse);

      // Single opt-in reminder scheduled
      expect(
        (await notifications.getScheduledReminderIds()).getOrThrow(),
        ['habit_${created.id}'],
      );

      // Check-in twice on same day -> idempotent per day
      await repo.checkIn(id: created.id, localDate: DateTime(2026, 12, 27));
      final checked = (await repo.checkIn(
        id: created.id,
        localDate: DateTime(2026, 12, 27),
      )).getOrThrow();
      expect(checked.checkIns.length, 1);

      // Edit habit
      final edited = (await repo.updateHabit(
        id: created.id,
        title: 'Brisk Walk',
        frequency: HabitFrequency.weekdays,
        targetValue: 45,
        targetUnit: 'min',
        reminderHour: 8,
        reminderMinute: 0,
      )).getOrThrow();
      expect(edited.title, 'Brisk Walk');
      expect(edited.reminderHm, '08:00');

      // Sync via RepositorySyncWorker
      final worker = RepositorySyncWorker()
        ..registerHandler(
          GenericEntitySyncHandler<HabitEntity>(
            entityType: 'habits',
            remote: remote,
            repository: repo.syncedRepository,
          ),
        );
      for (final op in await queue.getEligibleOperations()) {
        final dispatchRes = await worker.dispatch(op);
        expect(dispatchRes.status.name, 'success');
      }
      final synced = (await repo.getHabits('u-1')).getOrThrow();
      expect(synced.first.isSynced, isTrue);

      // Archive cancels reminder and hides from active list
      await repo.setArchived(created.id, archived: true);
      expect(
        (await notifications.getScheduledReminderIds()).getOrThrow(),
        isEmpty,
      );
      expect((await repo.getHabits('u-1')).getOrThrow(), isEmpty);
      expect(
        (await repo.getHabits('u-1', includeArchived: true)).getOrThrow().length,
        1,
      );
    });
  });

  group('HabitTrackingScreen Widget Flow', () {
    testWidgets('creates habit, checks in for streak, edits, and archives', (tester) async {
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
        initialSession: const AuthSessionSnapshot(userId: 'u-hab-widget'),
      );
      addTearDown(gateway.dispose);
      final navNotifier = AuthNavNotifier(gateway: gateway);

      final router = createRouter(
        authNotifier: navNotifier,
        initialLocation: AppRoutes.habits,
        habitsBuilder: (_) => const HabitTrackingScreen(),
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

      expect(find.byKey(const Key('habit_empty_history')), findsOneWidget);

      // 1. Empty submit triggers validation error panel
      await tester.ensureVisible(find.byKey(const Key('habit_submit_button')));
      await tester.tap(find.byKey(const Key('habit_submit_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('habit_error_panel')), findsOneWidget);

      // 2. Create habit with optional reminder
      await tester.enterText(
        find.byKey(const Key('habit_title_input')),
        'Morning Walk',
      );
      await tester.enterText(
        find.byKey(const Key('habit_reminder_input')),
        '08:30',
      );
      await tester.ensureVisible(find.byKey(const Key('habit_submit_button')));
      await tester.tap(find.byKey(const Key('habit_submit_button')));
      await tester.pumpAndSettle();

      expect(find.text('Morning Walk'), findsOneWidget);
      expect(find.text('0 days streak • 0 check-ins'), findsOneWidget);
      expect(find.text('Pending sync'), findsOneWidget);

      // 3. Check in -> 1 day streak
      await tester.ensureVisible(find.text('Check In').first);
      await tester.tap(find.text('Check In').first);
      await tester.pumpAndSettle();

      expect(find.text('Checked In'), findsOneWidget);
      expect(find.text('1 day streak • 1 check-ins'), findsOneWidget);

      // 4. Edit habit -> Evening Walk
      final editIcon = find.byIcon(Icons.edit_outlined).first;
      await tester.ensureVisible(editIcon);
      await tester.tap(editIcon);
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('habit_edit_title_input')),
        'Evening Walk',
      );
      await tester.tap(find.byKey(const Key('habit_edit_save')));
      await tester.pumpAndSettle();

      expect(find.text('Evening Walk'), findsOneWidget);

      // 5. Archive -> disappears from active list, visible when Show Archived toggled
      final archiveIcon = find.byIcon(Icons.archive_outlined).first;
      await tester.ensureVisible(archiveIcon);
      await tester.tap(archiveIcon);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('habit_empty_history')), findsOneWidget);

      await tester.ensureVisible(
        find.byKey(const Key('habit_show_archived_toggle')),
      );
      await tester.tap(find.byKey(const Key('habit_show_archived_toggle')));
      await tester.pumpAndSettle();

      expect(find.text('Evening Walk'), findsOneWidget);
    });
  });
}
