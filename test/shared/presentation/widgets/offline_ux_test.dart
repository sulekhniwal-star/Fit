import 'package:fitkarma/core/database/app_database.dart';
import 'package:fitkarma/core/errors/failure.dart';
import 'package:fitkarma/core/localization/app_language.dart';
import 'package:fitkarma/core/localization/app_strings.dart';
import 'package:fitkarma/core/sync/connectivity_service.dart';
import 'package:fitkarma/core/sync/drift_outbox_queue.dart';
import 'package:fitkarma/core/sync/outbox_models.dart';
import 'package:fitkarma/core/sync/sync_providers.dart';
import 'package:fitkarma/core/sync/sync_state.dart';
import 'package:fitkarma/core/sync/sync_worker.dart';
import 'package:fitkarma/shared/presentation/widgets/app_scaffold.dart';
import 'package:fitkarma/shared/presentation/widgets/offline_indicator_banner.dart';
import 'package:fitkarma/shared/presentation/widgets/sync_failure_details_sheet.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _SuccessWorker implements ISyncWorker {
  int calls = 0;

  @override
  Future<SyncDispatchResult> dispatch(OutboxOperation operation) async {
    calls++;
    return const SyncDispatchResult.success();
  }
}

Widget _wrapWithApp(Widget child, {List<dynamic> overrides = const []}) {
  return ProviderScope(
    overrides: overrides.cast(),
    child: MaterialApp(
      locale: const Locale('en'),
      supportedLocales: AppLanguage.supportedLocales,
      localizationsDelegates: const [AppStrings.delegate],
      home: child,
    ),
  );
}

void main() {
  group('OfflineIndicatorBanner & SyncFailureDetailsSheet', () {
    testWidgets('hides quietly when online, synced/idle, and pendingCount == 0', (tester) async {
      await tester.pumpWidget(
        _wrapWithApp(
          const Scaffold(
            body: OfflineIndicatorBanner(
              isOffline: false,
              pendingCount: 0,
              syncState: SyncState(status: SyncStatus.synced),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('offline_banner_tap_target')), findsNothing);
    });

    testWidgets('shows offline + pending count and keeps core app interactive', (tester) async {
      var localActionCount = 0;

      await tester.pumpWidget(
        _wrapWithApp(
          AppScaffold(
            body: Column(
              children: [
                OfflineIndicatorBanner(
                  isOffline: true,
                  pendingCount: 3,
                  syncState: const SyncState(
                    status: SyncStatus.error,
                    errorCode: FailureCodes.offlineQueued,
                  ),
                  onRetry: () {},
                ),
                ElevatedButton(
                  key: const Key('offline_local_log_btn'),
                  onPressed: () => localActionCount++,
                  child: const Text('Log Meal Locally'),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('3 pending'), findsOneWidget);
      // Core app remains usable offline
      await tester.tap(find.byKey(const Key('offline_local_log_btn')));
      expect(localActionCount, 1);

      // Tapping banner opens SyncFailureDetailsSheet with FK-3001 & SQLCipher note
      await tester.tap(find.byKey(const Key('offline_banner_tap_target')));
      await tester.pumpAndSettle();

      expect(find.byType(SyncFailureDetailsSheet), findsOneWidget);
      expect(find.textContaining('Connectivity: Offline'), findsOneWidget);
      expect(find.textContaining('Pending sync items: 3'), findsOneWidget);
      expect(find.text('Code: ${FailureCodes.offlineQueued}'), findsOneWidget);
      expect(find.textContaining('SQLCipher'), findsOneWidget);
    });

    testWidgets('disables duplicate retry and shows spinner while syncing', (tester) async {
      await tester.pumpWidget(
        _wrapWithApp(
          Scaffold(
            body: OfflineIndicatorBanner(
              isOffline: false,
              pendingCount: 2,
              syncState: const SyncState(status: SyncStatus.syncing),
              onRetry: () {},
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      final retryBtn = tester.widget<IconButton>(
        find.byKey(const Key('offline_banner_retry_button')),
      );
      expect(retryBtn.onPressed, isNull);
    });

    testWidgets('AppScaffold(autoSyncBanner: true) triggers SyncCoordinator.syncNow() on retry', (tester) async {
      final db = AppDatabase.forTesting();
      addTearDown(db.close);
      final queue = DriftOutboxQueue(db.syncOutboxDao);
      final connectivity = InMemoryConnectivityService(initialConnected: true);
      addTearDown(connectivity.dispose);
      final worker = _SuccessWorker();

      final now = DateTime.utc(2026, 11, 28, 10, 0);
      await queue.enqueue(
        OutboxOperation(
          id: 'op-ux-1',
          entityType: 'profile',
          entityId: 'u-1',
          operation: OutboxOperationType.upsert,
          payload: const {'ok': true},
          idempotencyKey: 'idem-ux-1',
          createdAt: now,
          updatedAt: now,
        ),
      );

      await tester.pumpWidget(
        _wrapWithApp(
          const AppScaffold(
            autoSyncBanner: true,
            body: Center(child: Text('Body')),
          ),
          overrides: [
            outboxQueueProvider.overrideWithValue(queue),
            syncWorkerProvider.overrideWithValue(worker),
            connectivityServiceProvider.overrideWithValue(connectivity),
            pendingOutboxCountProvider.overrideWithValue(1),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('offline_banner_retry_button')), findsOneWidget);
      await tester.tap(find.byKey(const Key('offline_banner_retry_button')));
      await tester.pumpAndSettle();

      expect(worker.calls, 1);
    });
  });
}
