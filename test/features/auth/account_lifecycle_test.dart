import 'package:fitkarma/core/errors/failure.dart';
import 'package:fitkarma/core/errors/result.dart';
import 'package:fitkarma/core/routing/auth_nav_state.dart';
import 'package:fitkarma/core/services/local_data_wipe_coordinator.dart';
import 'package:fitkarma/core/supabase/supabase_auth_gateway.dart';
import 'package:fitkarma/core/supabase/supabase_service_boundary.dart';
import 'package:fitkarma/features/auth/data/account_lifecycle_service_impl.dart';
import 'package:fitkarma/features/auth/domain/account_lifecycle.dart';
import 'package:fitkarma/features/auth/presentation/delete_account_dialog.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final fixedNow = DateTime.utc(2026, 11, 28, 6, 0);

  group('LocalDataWipeCoordinator', () {
    test('wipes all registered stores and isolates individual store failures', () async {
      final coordinator = LocalDataWipeCoordinator();
      final wipedOrder = <String>[];

      coordinator.registerWipeableStore('user_profile', (uid) async {
        wipedOrder.add('user_profile:$uid');
      });
      coordinator.registerWipeableStore('broken_store', (_) async {
        throw StateError('disk locked');
      });
      coordinator.registerWipeableStore('wellness_profile', (uid) async {
        wipedOrder.add('wellness_profile:$uid');
      });

      final report = await coordinator.wipeAll(userId: 'u-1');
      expect(report.allSucceeded, isFalse);
      expect(report.wipedStores, ['user_profile', 'wellness_profile']);
      expect(report.failedStores.keys, ['broken_store']);
      expect(wipedOrder, ['user_profile:u-1', 'wellness_profile:u-1']);
    });
  });

  group('AccountLifecycleServiceImpl', () {
    test('restoreSession handles noSession, restored, and expired with local wipe', () async {
      final gateway = MockSupabaseAuthGateway();
      addTearDown(gateway.dispose);
      final serviceBoundary = MockSupabaseServiceBoundary(authGateway: gateway);
      final coordinator = LocalDataWipeCoordinator();
      final navNotifier = AuthNavNotifier(gateway: gateway);
      addTearDown(navNotifier.dispose);

      var profileWiped = false;
      coordinator.registerWipeableStore('user_profile', (_) async {
        profileWiped = true;
      });

      final lifecycle = AccountLifecycleServiceImpl(
        authGateway: gateway,
        serviceBoundary: serviceBoundary,
        wipeCoordinator: coordinator,
        authNavNotifier: navNotifier,
        nowUtc: () => fixedNow,
      );

      // 1. No session
      final noSess = await lifecycle.restoreSession();
      expect(noSess.status, SessionRestorationStatus.noSession);
      expect(navNotifier.isAuthenticated, isFalse);

      // 2. Valid non-expired session -> restored
      gateway.setMockSession(
        AuthSessionSnapshot(
          userId: 'u-valid',
          expiresAt: fixedNow.add(const Duration(hours: 1)),
        ),
      );
      final restored = await lifecycle.restoreSession();
      expect(restored.status, SessionRestorationStatus.restored);
      expect(restored.session?.userId, 'u-valid');
      expect(navNotifier.isAuthenticated, isTrue);
      expect(profileWiped, isFalse);

      // 3. Expired session -> wipes local data BEFORE terminating session
      gateway.setMockSession(
        AuthSessionSnapshot(
          userId: 'u-expired',
          expiresAt: fixedNow.subtract(const Duration(minutes: 1)),
        ),
      );
      final expired = await lifecycle.restoreSession();
      expect(expired.status, SessionRestorationStatus.expired);
      expect(profileWiped, isTrue);
      expect(gateway.currentUserId, isNull);
      expect(navNotifier.isAuthenticated, isFalse);
    });

    test('logout respects wipeLocalData flag and handleSessionExpiration wipes safely', () async {
      final gateway = MockSupabaseAuthGateway(
        initialSession: AuthSessionSnapshot(
          userId: 'u-1',
          expiresAt: fixedNow.add(const Duration(hours: 1)),
        ),
      );
      addTearDown(gateway.dispose);
      final serviceBoundary = MockSupabaseServiceBoundary(authGateway: gateway);
      final coordinator = LocalDataWipeCoordinator();
      final navNotifier = AuthNavNotifier(gateway: gateway);
      addTearDown(navNotifier.dispose);

      var wipeCount = 0;
      coordinator.registerWipeableStore('user_profile', (_) async {
        wipeCount++;
      });

      final lifecycle = AccountLifecycleServiceImpl(
        authGateway: gateway,
        serviceBoundary: serviceBoundary,
        wipeCoordinator: coordinator,
        authNavNotifier: navNotifier,
        nowUtc: () => fixedNow,
      );

      // Logout without wipe
      expect((await lifecycle.logout(wipeLocalData: false)).isSuccess, isTrue);
      expect(wipeCount, 0);
      expect(navNotifier.isAuthenticated, isFalse);

      // Re-authenticate then logout WITH wipe
      gateway.setMockSession(const AuthSessionSnapshot(userId: 'u-1'));
      expect((await lifecycle.logout(wipeLocalData: true)).isSuccess, isTrue);
      expect(wipeCount, 1);
      expect(navNotifier.isAuthenticated, isFalse);

      // Re-authenticate then handleSessionExpiration
      gateway.setMockSession(const AuthSessionSnapshot(userId: 'u-1'));
      expect((await lifecycle.handleSessionExpiration()).isSuccess, isTrue);
      expect(wipeCount, 2);
      expect(gateway.currentUserId, isNull);
      expect(navNotifier.isAuthenticated, isFalse);
    });

    test('requestAccountDeletion enforces confirmation, dispatches data-erasure, issues 30-day receipt, and wipes locally', () async {
      final gateway = MockSupabaseAuthGateway(
        initialSession: const AuthSessionSnapshot(userId: 'u-del-1'),
      );
      addTearDown(gateway.dispose);
      final serviceBoundary = MockSupabaseServiceBoundary(authGateway: gateway);
      final coordinator = LocalDataWipeCoordinator();
      final navNotifier = AuthNavNotifier(gateway: gateway);
      addTearDown(navNotifier.dispose);

      var localWiped = false;
      coordinator.registerWipeableStore('user_profile', (_) async {
        localWiped = true;
      });

      String? capturedIdemKey;
      Map<String, dynamic>? capturedPayload;
      serviceBoundary.registerEdgeHandler('data-erasure', (
        reqId,
        idemKey,
        payload,
      ) async {
        capturedIdemKey = idemKey;
        capturedPayload = payload;
        return Result.success(
          EdgeEnvelopeResponse(
            requestId: reqId,
            data: {
              'deletion_request_id': 'del-req-99',
              'user_id': payload['user_id'],
              'requested_at': fixedNow.toIso8601String(),
              'scheduled_purge_at':
                  fixedNow.add(const Duration(days: 30)).toIso8601String(),
              'grace_period_days': 30,
              'status': 'scheduled',
            },
          ),
        );
      });
      serviceBoundary.registerEdgeHandler('data-erasure-cancel', (
        reqId,
        _,
        payload,
      ) async {
        return Result.success(
          EdgeEnvelopeResponse(requestId: reqId, data: {'cancelled': true}),
        );
      });

      final lifecycle = AccountLifecycleServiceImpl(
        authGateway: gateway,
        serviceBoundary: serviceBoundary,
        wipeCoordinator: coordinator,
        authNavNotifier: navNotifier,
        nowUtc: () => fixedNow,
      );

      // Rejects without explicit confirmation
      final unconfirmed = await lifecycle.requestAccountDeletion(
        confirmDataLoss: false,
      );
      expect(unconfirmed.isFailure, isTrue);
      expect(unconfirmed.failureOrNull, isA<ValidationFailure>());

      // Dispatches deletion request, wipes local cache, terminates session
      final receiptRes = await lifecycle.requestAccountDeletion(
        reason: 'Switching devices',
        confirmDataLoss: true,
        idempotencyKey: 'idem-del-1',
      );
      expect(receiptRes.isSuccess, isTrue);
      final receipt = receiptRes.getOrThrow();
      expect(receipt.deletionRequestId, 'del-req-99');
      expect(receipt.gracePeriodDays, 30);
      expect(receipt.isGracePeriodActive(nowUtc: fixedNow), isTrue);
      expect(capturedIdemKey, 'idem-del-1');
      expect(capturedPayload?['reason'], 'Switching devices');
      expect(localWiped, isTrue);
      expect(gateway.currentUserId, isNull);
      expect(navNotifier.isAuthenticated, isFalse);

      // Cancel deletion hook
      final cancelRes = await lifecycle.cancelAccountDeletion(
        deletionRequestId: 'del-req-99',
      );
      expect(cancelRes.isSuccess, isTrue);
    });

    test('initiateAccountRecovery supports phone OTP and email magic link', () async {
      final gateway = MockSupabaseAuthGateway();
      addTearDown(gateway.dispose);
      final lifecycle = AccountLifecycleServiceImpl(
        authGateway: gateway,
        serviceBoundary: MockSupabaseServiceBoundary(authGateway: gateway),
        wipeCoordinator: LocalDataWipeCoordinator(),
        authNavNotifier: AuthNavNotifier(gateway: gateway),
      );

      final phoneRes = await lifecycle.initiateAccountRecovery(
        const AccountRecoveryRequest(
          channel: RecoveryChannel.phoneOtp,
          identifier: '9876543210',
        ),
      );
      expect(phoneRes.isSuccess, isTrue);
      expect(gateway.lastRequestedPhone, '+919876543210');

      final badEmail = await lifecycle.initiateAccountRecovery(
        const AccountRecoveryRequest(
          channel: RecoveryChannel.emailMagicLink,
          identifier: 'not-an-email',
        ),
      );
      expect(badEmail.isFailure, isTrue);
      expect(badEmail.failureOrNull, isA<ValidationFailure>());

      final emailRes = await lifecycle.initiateAccountRecovery(
        const AccountRecoveryRequest(
          channel: RecoveryChannel.emailMagicLink,
          identifier: 'asha@fitkarma.in',
        ),
      );
      expect(emailRes.isSuccess, isTrue);
      expect(gateway.lastRecoveryEmail, 'asha@fitkarma.in');
    });
  });

  group('DeleteAccountDialog', () {
    testWidgets('requires explicit confirmation checkbox before returning result', (tester) async {
      DeleteAccountDialogResult? dialogResult;

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () async {
                      dialogResult = await showDialog<DeleteAccountDialogResult>(
                        context: context,
                        builder: (_) => const DeleteAccountDialog(),
                      );
                    },
                    child: const Text('Open'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      // Confirm disabled initially
      final submitBtn = tester.widget<ElevatedButton>(
        find.byKey(const Key('delete_account_submit_button')),
      );
      expect(submitBtn.onPressed, isNull);

      await tester.enterText(
        find.byKey(const Key('delete_account_reason_input')),
        'Privacy preference',
      );
      await tester.tap(
        find.byKey(const Key('delete_account_confirm_checkbox')),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('delete_account_submit_button')));
      await tester.pumpAndSettle();

      expect(dialogResult, isNotNull);
      expect(dialogResult!.confirmed, isTrue);
      expect(dialogResult!.reason, 'Privacy preference');
    });
  });
}
