import 'dart:async';

import 'package:fitkarma/core/errors/failure.dart';
import 'package:fitkarma/core/providers/app_providers.dart';
import 'package:fitkarma/core/sync/repository/sync_data_sources.dart';
import 'package:fitkarma/core/sync/sync_providers.dart';
import 'package:fitkarma/features/health_tracking/data/encrypted_vitals_local_data_source.dart';
import 'package:fitkarma/features/health_tracking/data/local_first_vitals_repository.dart';
import 'package:fitkarma/features/health_tracking/data/medication_local_cipher.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_unit.dart';
import 'package:fitkarma/features/health_tracking/domain/vitals/vitals_entry.dart';
import 'package:fitkarma/features/health_tracking/domain/vitals/vitals_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

class VitalsState {
  final List<BloodPressureEntry> bpEntries;
  final List<GlucoseEntry> glucoseEntries;
  final HealthUnit selectedGlucoseUnit;
  final GlucoseMealContext selectedMealContext;
  final bool isLoading;
  final Failure? bpError;
  final Failure? glucoseError;

  const VitalsState({
    this.bpEntries = const [],
    this.glucoseEntries = const [],
    this.selectedGlucoseUnit = HealthUnit.mgPerDl,
    this.selectedMealContext = GlucoseMealContext.unspecified,
    this.isLoading = false,
    this.bpError,
    this.glucoseError,
  });

  VitalsState copyWith({
    List<BloodPressureEntry>? bpEntries,
    List<GlucoseEntry>? glucoseEntries,
    HealthUnit? selectedGlucoseUnit,
    GlucoseMealContext? selectedMealContext,
    bool? isLoading,
    Failure? bpError,
    bool clearBpError = false,
    Failure? glucoseError,
    bool clearGlucoseError = false,
  }) {
    return VitalsState(
      bpEntries: bpEntries ?? this.bpEntries,
      glucoseEntries: glucoseEntries ?? this.glucoseEntries,
      selectedGlucoseUnit: selectedGlucoseUnit ?? this.selectedGlucoseUnit,
      selectedMealContext: selectedMealContext ?? this.selectedMealContext,
      isLoading: isLoading ?? this.isLoading,
      bpError: clearBpError ? null : (bpError ?? this.bpError),
      glucoseError:
          clearGlucoseError ? null : (glucoseError ?? this.glucoseError),
    );
  }
}

/// Manages encrypted local-first blood pressure & manual glucose logging.
class VitalsController extends StateNotifier<VitalsState> {
  final VitalsRepository _repository;
  final String _userId;
  final Future<void> Function()? _onTriggerSync;
  StreamSubscription<List<BloodPressureEntry>>? _bpSub;
  StreamSubscription<List<GlucoseEntry>>? _glucoseSub;

  VitalsController({
    required this._repository,
    required this._userId,
    this._onTriggerSync,
  }) : super(const VitalsState()) {
    _bpSub = _repository.watchBloodPressureHistory(_userId).listen((list) {
      if (!mounted) return;
      state = state.copyWith(bpEntries: list);
    });
    _glucoseSub = _repository.watchGlucoseHistory(_userId).listen((list) {
      if (!mounted) return;
      state = state.copyWith(glucoseEntries: list);
    });
  }

  void setGlucoseUnit(HealthUnit unit) {
    if (unit != HealthUnit.mgPerDl && unit != HealthUnit.mmolPerL) return;
    state = state.copyWith(selectedGlucoseUnit: unit, clearGlucoseError: true);
  }

  void setMealContext(GlucoseMealContext context) {
    state = state.copyWith(selectedMealContext: context);
  }

  void clearBpError() {
    if (state.bpError != null) state = state.copyWith(clearBpError: true);
  }

  void clearGlucoseError() {
    if (state.glucoseError != null) {
      state = state.copyWith(clearGlucoseError: true);
    }
  }

  Future<bool> addBloodPressure({
    required double systolic,
    required double diastolic,
    int? pulseBpm,
    String? note,
  }) async {
    state = state.copyWith(isLoading: true, clearBpError: true);
    final res = await _repository.logBloodPressure(
      userId: _userId,
      systolicMmHg: systolic,
      diastolicMmHg: diastolic,
      pulseBpm: pulseBpm,
      note: note,
    );
    if (!mounted) return false;
    if (res.isFailure) {
      state = state.copyWith(isLoading: false, bpError: res.failureOrNull);
      return false;
    }
    state = state.copyWith(isLoading: false, clearBpError: true);
    return true;
  }

  Future<void> deleteBloodPressure(String id) async {
    final res = await _repository.deleteBloodPressure(id);
    if (!mounted) return;
    if (res.isFailure) state = state.copyWith(bpError: res.failureOrNull);
  }

  Future<bool> addGlucose({required double value, String? note}) async {
    state = state.copyWith(isLoading: true, clearGlucoseError: true);
    final res = await _repository.logGlucose(
      userId: _userId,
      value: value,
      unit: state.selectedGlucoseUnit,
      mealContext: state.selectedMealContext,
      note: note,
    );
    if (!mounted) return false;
    if (res.isFailure) {
      state = state.copyWith(
        isLoading: false,
        glucoseError: res.failureOrNull,
      );
      return false;
    }
    state = state.copyWith(isLoading: false, clearGlucoseError: true);
    return true;
  }

  Future<void> deleteGlucose(String id) async {
    final res = await _repository.deleteGlucose(id);
    if (!mounted) return;
    if (res.isFailure) state = state.copyWith(glucoseError: res.failureOrNull);
  }

  Future<void> syncNow() async {
    await _onTriggerSync?.call();
    await _repository.syncBloodPressureFromServer(_userId);
    await _repository.syncGlucoseFromServer(_userId);
  }

  @override
  void dispose() {
    _bpSub?.cancel();
    _glucoseSub?.cancel();
    super.dispose();
  }
}

final vitalsCipherProvider = Provider<MedicationLocalCipher>((ref) {
  final userId =
      ref.watch(supabaseAuthGatewayProvider).currentUserId ??
      'local-onboarding-user';
  return KeyedStreamMedicationCipher.fromPassphrase('fitkarma-vitals-$userId');
});

final bpLocalDataSourceProvider =
    Provider<EncryptedJsonLocalDataSource<BloodPressureEntry>>((ref) {
      final cipher = ref.watch(vitalsCipherProvider);
      final ds = EncryptedJsonLocalDataSource<BloodPressureEntry>(
        cipher: cipher,
        fromJson: BloodPressureEntry.fromJson,
        withSync: (e, isSynced, lastSyncedAt) => e.copyWith(
          isSynced: isSynced,
          lastSyncedAt: lastSyncedAt ?? e.lastSyncedAt,
        ),
      );
      ref.onDispose(ds.dispose);
      return ds;
    });

final glucoseLocalDataSourceProvider =
    Provider<EncryptedJsonLocalDataSource<GlucoseEntry>>((ref) {
      final cipher = ref.watch(vitalsCipherProvider);
      final ds = EncryptedJsonLocalDataSource<GlucoseEntry>(
        cipher: cipher,
        fromJson: GlucoseEntry.fromJson,
        withSync: (e, isSynced, lastSyncedAt) => e.copyWith(
          isSynced: isSynced,
          lastSyncedAt: lastSyncedAt ?? e.lastSyncedAt,
        ),
      );
      ref.onDispose(ds.dispose);
      return ds;
    });

final vitalsRepositoryProvider = Provider<VitalsRepository>((ref) {
  final bpLocal = ref.watch(bpLocalDataSourceProvider);
  final glucoseLocal = ref.watch(glucoseLocalDataSourceProvider);
  final boundary = ref.watch(supabaseServiceBoundaryProvider);
  final queue = ref.watch(outboxQueueProvider);
  final bpRemote = SupabaseTableRemoteDataSource<BloodPressureEntry>(
    boundary: boundary,
    table: 'health_observations',
    fromJson: BloodPressureEntry.fromJson,
  );
  final glucoseRemote = SupabaseTableRemoteDataSource<GlucoseEntry>(
    boundary: boundary,
    table: 'health_observations',
    fromJson: GlucoseEntry.fromJson,
  );
  return LocalFirstVitalsRepository(
    bpLocal: bpLocal,
    bpRemote: bpRemote,
    glucoseLocal: glucoseLocal,
    glucoseRemote: glucoseRemote,
    outboxQueue: queue,
  );
});

final vitalsControllerProvider =
    StateNotifierProvider<VitalsController, VitalsState>((ref) {
      final repo = ref.watch(vitalsRepositoryProvider);
      final userId =
          ref.watch(supabaseAuthGatewayProvider).currentUserId ??
          'local-onboarding-user';
      return VitalsController(
        repository: repo,
        userId: userId,
        onTriggerSync: () =>
            ref.read(syncCoordinatorProvider.notifier).syncNow(),
      );
    });
