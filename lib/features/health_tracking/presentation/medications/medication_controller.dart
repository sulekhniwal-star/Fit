import 'dart:async';

import 'package:fitkarma/core/errors/failure.dart';
import 'package:fitkarma/core/providers/app_providers.dart';
import 'package:fitkarma/core/sync/repository/sync_data_sources.dart';
import 'package:fitkarma/core/sync/sync_providers.dart';
import 'package:fitkarma/features/health_tracking/data/encrypted_medication_local_data_source.dart';
import 'package:fitkarma/features/health_tracking/data/local_first_medication_repository.dart';
import 'package:fitkarma/features/health_tracking/data/medication_local_cipher.dart';
import 'package:fitkarma/features/health_tracking/domain/medications/medication_record.dart';
import 'package:fitkarma/features/health_tracking/domain/medications/medication_reminder_gateway.dart';
import 'package:fitkarma/features/health_tracking/domain/medications/medication_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

class MedicationState {
  final List<MedicationRecord> records;
  final bool hideSensitiveDetails;
  final bool isLoading;
  final Failure? error;

  const MedicationState({
    this.records = const [],
    this.hideSensitiveDetails = true,
    this.isLoading = false,
    this.error,
  });

  MedicationState copyWith({
    List<MedicationRecord>? records,
    bool? hideSensitiveDetails,
    bool? isLoading,
    Failure? error,
    bool clearError = false,
  }) {
    return MedicationState(
      records: records ?? this.records,
      hideSensitiveDetails: hideSensitiveDetails ?? this.hideSensitiveDetails,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

/// Manages encrypted local-first medication logging, schedule status, and sync.
class MedicationController extends StateNotifier<MedicationState> {
  final MedicationRepository _repository;
  final String _userId;
  final Future<void> Function()? _onTriggerSync;
  StreamSubscription<List<MedicationRecord>>? _sub;

  MedicationController({
    required this._repository,
    required this._userId,
    this._onTriggerSync,
  }) : super(const MedicationState()) {
    _sub = _repository
        .watchMedications(actingUserId: _userId, ownerUserId: _userId)
        .listen((records) {
          if (!mounted) return;
          state = state.copyWith(records: records);
        });
  }

  void toggleSensitiveVisibility() {
    state = state.copyWith(hideSensitiveDetails: !state.hideSensitiveDetails);
  }

  void clearError() {
    if (state.error != null) {
      state = state.copyWith(clearError: true);
    }
  }

  static List<MedicationScheduleSlot> parseScheduleSlots(String raw) {
    if (raw.trim().isEmpty) return const [];
    final slots = <MedicationScheduleSlot>[];
    for (final token in raw.split(',')) {
      final parts = token.trim().split(':');
      if (parts.length != 2) {
        return const [MedicationScheduleSlot(hour: -1, minute: -1)];
      }
      final h = int.tryParse(parts[0]) ?? -1;
      final m = int.tryParse(parts[1]) ?? -1;
      slots.add(MedicationScheduleSlot(hour: h, minute: m));
    }
    return slots;
  }

  Future<bool> addMedication({
    required String name,
    required String dosage,
    required String frequency,
    String? instructions,
    String scheduleRaw = '',
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    final res = await _repository.addMedication(
      actingUserId: _userId,
      ownerUserId: _userId,
      name: name,
      dosage: dosage,
      frequency: frequency,
      instructions: instructions,
      scheduleSlots: parseScheduleSlots(scheduleRaw),
    );
    if (!mounted) return false;
    if (res.isFailure) {
      state = state.copyWith(isLoading: false, error: res.failureOrNull);
      return false;
    }
    state = state.copyWith(isLoading: false, clearError: true);
    return true;
  }

  Future<void> logDose(String id, MedicationDoseStatus status) async {
    final res = await _repository.logDoseStatus(
      actingUserId: _userId,
      id: id,
      doseStatus: status,
    );
    if (!mounted) return;
    if (res.isFailure) {
      state = state.copyWith(error: res.failureOrNull);
    }
  }

  Future<void> updateStatus(String id, MedicationStatus status) async {
    final res = await _repository.updateStatus(
      actingUserId: _userId,
      id: id,
      status: status,
    );
    if (!mounted) return;
    if (res.isFailure) {
      state = state.copyWith(error: res.failureOrNull);
    }
  }

  Future<void> deleteMedication(String id) async {
    final res = await _repository.deleteMedication(
      actingUserId: _userId,
      id: id,
    );
    if (!mounted) return;
    if (res.isFailure) {
      state = state.copyWith(error: res.failureOrNull);
    }
  }

  Future<void> syncNow() async {
    await _onTriggerSync?.call();
    await _repository.syncFromServer(
      actingUserId: _userId,
      ownerUserId: _userId,
    );
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}

final medicationLocalCipherProvider = Provider<MedicationLocalCipher>((ref) {
  final userId =
      ref.watch(supabaseAuthGatewayProvider).currentUserId ??
      'local-onboarding-user';
  return KeyedStreamMedicationCipher.fromPassphrase('fitkarma-med-$userId');
});

final medicationLocalDataSourceProvider =
    Provider<EncryptedMedicationLocalDataSource>((ref) {
      final cipher = ref.watch(medicationLocalCipherProvider);
      final ds = EncryptedMedicationLocalDataSource(cipher: cipher);
      ref.onDispose(ds.dispose);
      return ds;
    });

final medicationReminderGatewayProvider = Provider<MedicationReminderGateway>(
  (ref) => InMemoryMedicationReminderGateway(),
);

final medicationRepositoryProvider = Provider<MedicationRepository>((ref) {
  final local = ref.watch(medicationLocalDataSourceProvider);
  final boundary = ref.watch(supabaseServiceBoundaryProvider);
  final queue = ref.watch(outboxQueueProvider);
  final reminders = ref.watch(medicationReminderGatewayProvider);
  final remote = SupabaseTableRemoteDataSource<MedicationRecord>(
    boundary: boundary,
    table: 'medications',
    fromJson: MedicationRecord.fromJson,
  );
  return LocalFirstMedicationRepository(
    local: local,
    remote: remote,
    outboxQueue: queue,
    reminderGateway: reminders,
  );
});

final medicationControllerProvider =
    StateNotifierProvider<MedicationController, MedicationState>((ref) {
      final repo = ref.watch(medicationRepositoryProvider);
      final userId =
          ref.watch(supabaseAuthGatewayProvider).currentUserId ??
          'local-onboarding-user';
      return MedicationController(
        repository: repo,
        userId: userId,
        onTriggerSync: () =>
            ref.read(syncCoordinatorProvider.notifier).syncNow(),
      );
    });
