import 'dart:async';

import 'package:fitkarma/core/errors/failure.dart';
import 'package:fitkarma/core/providers/app_providers.dart';
import 'package:fitkarma/core/sync/repository/sync_data_sources.dart';
import 'package:fitkarma/core/sync/sync_providers.dart';
import 'package:fitkarma/features/health_tracking/data/body_measurement_local_data_source.dart';
import 'package:fitkarma/features/health_tracking/data/local_first_body_measurement_repository.dart';
import 'package:fitkarma/features/health_tracking/domain/body_measurements/body_measurement_entry.dart';
import 'package:fitkarma/features/health_tracking/domain/body_measurements/body_measurement_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

class BodyMeasurementState {
  final List<BodyMeasurementEntry> entries;
  final LengthUnit selectedUnit;
  final bool isLoading;
  final Failure? error;

  const BodyMeasurementState({
    this.entries = const [],
    this.selectedUnit = LengthUnit.cm,
    this.isLoading = false,
    this.error,
  });

  BodyMeasurementEntry? get latest => entries.isEmpty ? null : entries.first;

  BodyMeasurementState copyWith({
    List<BodyMeasurementEntry>? entries,
    LengthUnit? selectedUnit,
    bool? isLoading,
    Failure? error,
    bool clearError = false,
  }) {
    return BodyMeasurementState(
      entries: entries ?? this.entries,
      selectedUnit: selectedUnit ?? this.selectedUnit,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

/// Manages local-first body measurements, unit normalization, edit/delete, and sync.
class BodyMeasurementController extends StateNotifier<BodyMeasurementState> {
  final BodyMeasurementRepository _repository;
  final String _userId;
  final Future<void> Function()? _onTriggerSync;
  StreamSubscription<List<BodyMeasurementEntry>>? _historySub;

  BodyMeasurementController({
    required this._repository,
    required this._userId,
    this._onTriggerSync,
  }) : super(const BodyMeasurementState()) {
    _historySub = _repository.watchHistory(_userId).listen((entries) {
      if (!mounted) return;
      state = state.copyWith(entries: entries);
    });
  }

  void setUnit(LengthUnit unit) {
    state = state.copyWith(selectedUnit: unit, clearError: true);
  }

  void clearError() {
    if (state.error != null) {
      state = state.copyWith(clearError: true);
    }
  }

  Future<bool> addEntry({
    double? waist,
    double? hip,
    double? chest,
    double? arm,
    double? thigh,
    double? bodyFatPercent,
    DateTime? recordedAt,
    String? note,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    final res = await _repository.logMeasurement(
      userId: _userId,
      unit: state.selectedUnit,
      waist: waist,
      hip: hip,
      chest: chest,
      arm: arm,
      thigh: thigh,
      bodyFatPercent: bodyFatPercent,
      recordedAt: recordedAt,
      note: note,
    );
    if (!mounted) return false;
    if (res.isFailure) {
      state = state.copyWith(isLoading: false, error: res.failureOrNull);
      return false;
    }
    state = state.copyWith(isLoading: false, clearError: true);
    return true;
  }

  Future<bool> editEntry({
    required String id,
    required LengthUnit unit,
    double? waist,
    double? hip,
    double? chest,
    double? arm,
    double? thigh,
    double? bodyFatPercent,
    String? note,
  }) async {
    final res = await _repository.updateMeasurement(
      id: id,
      unit: unit,
      waist: waist,
      hip: hip,
      chest: chest,
      arm: arm,
      thigh: thigh,
      bodyFatPercent: bodyFatPercent,
      note: note,
    );
    if (!mounted) return false;
    if (res.isFailure) {
      state = state.copyWith(error: res.failureOrNull);
      return false;
    }
    state = state.copyWith(clearError: true);
    return true;
  }

  Future<void> deleteEntry(String id) async {
    final res = await _repository.deleteMeasurement(id);
    if (!mounted) return;
    if (res.isFailure) {
      state = state.copyWith(error: res.failureOrNull);
    }
  }

  Future<void> syncNow() async {
    await _onTriggerSync?.call();
    await _repository.syncFromServer(_userId);
  }

  @override
  void dispose() {
    _historySub?.cancel();
    super.dispose();
  }
}

final bodyMeasurementLocalDataSourceProvider =
    Provider<InMemoryBodyMeasurementLocalDataSource>((ref) {
      final ds = InMemoryBodyMeasurementLocalDataSource();
      ref.onDispose(ds.dispose);
      return ds;
    });

final bodyMeasurementRepositoryProvider = Provider<BodyMeasurementRepository>((
  ref,
) {
  final local = ref.watch(bodyMeasurementLocalDataSourceProvider);
  final boundary = ref.watch(supabaseServiceBoundaryProvider);
  final queue = ref.watch(outboxQueueProvider);
  final remote = SupabaseTableRemoteDataSource<BodyMeasurementEntry>(
    boundary: boundary,
    table: 'health_observations',
    fromJson: BodyMeasurementEntry.fromJson,
  );
  return LocalFirstBodyMeasurementRepository(
    local: local,
    remote: remote,
    outboxQueue: queue,
  );
});

final bodyMeasurementControllerProvider =
    StateNotifierProvider<BodyMeasurementController, BodyMeasurementState>((
      ref,
    ) {
      final repo = ref.watch(bodyMeasurementRepositoryProvider);
      final userId =
          ref.watch(supabaseAuthGatewayProvider).currentUserId ??
          'local-onboarding-user';
      return BodyMeasurementController(
        repository: repo,
        userId: userId,
        onTriggerSync: () =>
            ref.read(syncCoordinatorProvider.notifier).syncNow(),
      );
    });
