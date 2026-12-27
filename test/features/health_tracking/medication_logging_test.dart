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
import 'package:fitkarma/features/health_tracking/data/encrypted_medication_local_data_source.dart';
import 'package:fitkarma/features/health_tracking/data/local_first_medication_repository.dart';
import 'package:fitkarma/features/health_tracking/data/medication_local_cipher.dart';
import 'package:fitkarma/features/health_tracking/domain/medications/medication_record.dart';
import 'package:fitkarma/features/health_tracking/domain/medications/medication_reminder_gateway.dart';
import 'package:fitkarma/features/health_tracking/presentation/medications/medication_tracking_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final t0 = DateTime.utc(2026, 12, 20, 8, 0, 0);

  group('Medication Local Encryption & Redaction', () {
    test('stores opaque ciphertext locally, detects tampering, and redacts toString', () async {
      final cipher = KeyedStreamMedicationCipher.fromPassphrase('test-key-123');
      final local = EncryptedMedicationLocalDataSource(cipher: cipher);
      addTearDown(local.dispose);

      const secretName = 'Metformin Hydrochloride';
      const secretDosage = '500 mg';
      const secretInstructions = 'Take after evening meal';

      final record = MedicationRecord(
        id: 'med-enc-1',
        userId: 'u-1',
        name: secretName,
        dosage: secretDosage,
        frequency: 'Once daily',
        instructions: secretInstructions,
        scheduleSlots: const [MedicationScheduleSlot(hour: 20, minute: 0)],
        updatedAt: t0,
      );

      expect(record.toString(), isNot(contains(secretName)));
      expect(record.toString(), isNot(contains(secretDosage)));
      expect(record.toSafeLogSummary().values.join(' '), isNot(contains(secretName)));

      await local.upsertLocal(record, isSynced: false);

      final rawCipher = local.rawEncryptedPayload('med-enc-1');
      expect(rawCipher, isNotNull);
      expect(rawCipher, startsWith('v1:'));
      expect(rawCipher, isNot(contains(secretName)));
      expect(rawCipher, isNot(contains(secretDosage)));
      expect(rawCipher, isNot(contains(secretInstructions)));

      final decrypted = await local.getById('med-enc-1');
      expect(decrypted?.name, secretName);
      expect(decrypted?.dosage, secretDosage);
      expect(decrypted?.instructions, secretInstructions);

      // Tampering with ciphertext envelope fails integrity check
      final tampered = '${rawCipher!.substring(0, rawCipher.length - 2)}ff';
      expect(() => cipher.decryptJson(tampered), throwsFormatException);
    });
  });

  group('Access Control, Reminders, History, Deletion & Sync', () {
    test('enforces access boundary, schedules/cancels reminders, syncs, and scrubs on delete', () async {
      final db = AppDatabase.forTesting();
      addTearDown(db.close);
      final queue = DriftOutboxQueue(db.syncOutboxDao, nowUtc: () => t0);
      final cipher = KeyedStreamMedicationCipher.fromPassphrase('repo-key');
      final local = EncryptedMedicationLocalDataSource(cipher: cipher);
      addTearDown(local.dispose);
      final reminders = InMemoryMedicationReminderGateway();
      final boundary = MockSupabaseServiceBoundary();
      final remote = SupabaseTableRemoteDataSource<MedicationRecord>(
        boundary: boundary,
        table: 'medications',
        fromJson: MedicationRecord.fromJson,
      );

      final repo = LocalFirstMedicationRepository(
        local: local,
        remote: remote,
        outboxQueue: queue,
        reminderGateway: reminders,
        nowUtc: () => t0,
      );

      // Unauthenticated write fails with AuthFailure
      final unauth = await repo.addMedication(
        actingUserId: '',
        ownerUserId: 'u-1',
        name: 'Vitamin D3',
        dosage: '1000 IU',
        frequency: 'Daily',
      );
      expect(unauth.failureOrNull, isA<AuthFailure>());

      // Cross-user write fails with AuthZFailure
      final crossWrite = await repo.addMedication(
        actingUserId: 'u-other',
        ownerUserId: 'u-1',
        name: 'Vitamin D3',
        dosage: '1000 IU',
        frequency: 'Daily',
      );
      expect(crossWrite.failureOrNull, isA<AuthZFailure>());

      // Owner write succeeds & schedules reminders
      final created = (await repo.addMedication(
        actingUserId: 'u-1',
        ownerUserId: 'u-1',
        name: 'Vitamin D3',
        dosage: '1000 IU',
        frequency: 'Twice daily',
        instructions: 'With water',
        scheduleSlots: const [
          MedicationScheduleSlot(hour: 8, minute: 0),
          MedicationScheduleSlot(hour: 20, minute: 0),
        ],
        idempotencyKey: 'idem-med-1',
      )).getOrThrow();
      expect(created.isSynced, isFalse);

      final scheduledIds =
          (await reminders.getScheduledReminderIds(created.id)).getOrThrow();
      expect(scheduledIds, ['${created.id}@08:00', '${created.id}@20:00']);

      // Cross-user read denied without consent; allowed with explicit consent
      expect(
        (await repo.getMedications(
          actingUserId: 'u-family',
          ownerUserId: 'u-1',
        )).failureOrNull,
        isA<AuthZFailure>(),
      );
      expect(
        (await repo.getMedications(
          actingUserId: 'u-family',
          ownerUserId: 'u-1',
          hasExplicitDelegatedReadConsent: true,
        )).getOrThrow().length,
        1,
      );

      // Log dose status
      final withDose = (await repo.logDoseStatus(
        actingUserId: 'u-1',
        id: created.id,
        doseStatus: MedicationDoseStatus.taken,
      )).getOrThrow();
      expect(withDose.doseHistory.length, 1);
      expect(withDose.doseHistory.first.status, MedicationDoseStatus.taken);

      // Sync via RepositorySyncWorker
      final worker = RepositorySyncWorker()
        ..registerHandler(
          GenericEntitySyncHandler<MedicationRecord>(
            entityType: 'medications',
            remote: remote,
            repository: repo.syncedRepository,
          ),
        );
      for (final op in await queue.getEligibleOperations()) {
        final dispatchRes = await worker.dispatch(op);
        expect(dispatchRes.status.name, 'success');
      }
      final syncedList = (await repo.getMedications(
        actingUserId: 'u-1',
        ownerUserId: 'u-1',
      )).getOrThrow();
      expect(syncedList.first.isSynced, isTrue);

      // Pausing cancels reminders
      await repo.updateStatus(
        actingUserId: 'u-1',
        id: created.id,
        status: MedicationStatus.paused,
      );
      expect(
        (await reminders.getScheduledReminderIds(created.id)).getOrThrow(),
        isEmpty,
      );

      // Delete scrubs sensitive fields and removes from active list
      await repo.deleteMedication(actingUserId: 'u-1', id: created.id);
      expect(
        (await repo.getMedications(
          actingUserId: 'u-1',
          ownerUserId: 'u-1',
        )).getOrThrow(),
        isEmpty,
      );

      final pendingOps = await queue.getEligibleOperations();
      final deleteOp = pendingOps.firstWhere(
        (o) => o.operation == OutboxOperationType.delete,
      );
      expect(deleteOp.payload['name'], '[DELETED]');
      expect(deleteOp.payload['dosage'], '');
      expect(deleteOp.payload.containsKey('instructions'), isFalse);
    });
  });

  group('MedicationTrackingScreen Widget Flow', () {
    testWidgets('shows disclaimer, validates input, masks sensitive details, logs dose, and deletes', (tester) async {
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
        initialSession: const AuthSessionSnapshot(userId: 'u-med-widget'),
      );
      addTearDown(gateway.dispose);
      final navNotifier = AuthNavNotifier(gateway: gateway);

      final router = createRouter(
        authNotifier: navNotifier,
        initialLocation: AppRoutes.medications,
        medicationsBuilder: (_) => const MedicationTrackingScreen(),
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

      expect(find.byKey(const Key('med_disclaimer_card')), findsOneWidget);
      expect(find.byKey(const Key('med_empty_history')), findsOneWidget);

      // 1. Empty submit shows validation error panel
      await tester.ensureVisible(find.byKey(const Key('med_submit_button')));
      await tester.tap(find.byKey(const Key('med_submit_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('med_error_panel')), findsOneWidget);

      // 2. Save medication -> masked by default
      await tester.enterText(
        find.byKey(const Key('med_name_input')),
        'Omega 3',
      );
      await tester.enterText(
        find.byKey(const Key('med_dosage_input')),
        '1000 mg',
      );
      await tester.enterText(
        find.byKey(const Key('med_frequency_input')),
        'Once daily',
      );
      await tester.enterText(
        find.byKey(const Key('med_schedule_input')),
        '08:00',
      );
      await tester.ensureVisible(find.byKey(const Key('med_submit_button')));
      await tester.tap(find.byKey(const Key('med_submit_button')));
      await tester.pumpAndSettle();

      expect(find.text('•••••• (protected)'), findsOneWidget);
      expect(find.text('Omega 3'), findsNothing);
      expect(find.text('Pending sync'), findsOneWidget);

      // 3. Toggle visibility -> reveals name
      await tester.ensureVisible(find.byKey(const Key('med_toggle_privacy')));
      await tester.tap(find.byKey(const Key('med_toggle_privacy')));
      await tester.pumpAndSettle();
      expect(find.text('Omega 3'), findsOneWidget);

      // 4. Mark Taken -> logs dose history
      await tester.ensureVisible(find.text('Mark Taken').first);
      await tester.tap(find.text('Mark Taken').first);
      await tester.pumpAndSettle();
      expect(find.text('Latest dose: taken (1 logged)'), findsOneWidget);

      // 5. Delete -> returns to empty history
      final deleteIcon = find.byIcon(Icons.delete_outline).first;
      await tester.ensureVisible(deleteIcon);
      await tester.tap(deleteIcon);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('med_empty_history')), findsOneWidget);
    });
  });
}
