import 'dart:async';

import 'package:fitkarma/core/errors/failure.dart';
import 'package:fitkarma/core/providers/app_providers.dart';
import 'package:fitkarma/core/sync/repository/sync_data_sources.dart';
import 'package:fitkarma/core/sync/sync_providers.dart';
import 'package:fitkarma/features/health_tracking/data/local_first_weight_repository.dart';
import 'package:fitkarma/features/health_tracking/data/weight_local_data_source.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_unit.dart';
import 'package:fitkarma/features/health_tracking/domain/weight/weight_entry.dart';
import 'package:fitkarma/features/health_tracking/domain/weight/weight_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

class WeightState {
  final List<WeightEntry> entries;
  final WeightTrendSummary trend;
  final HealthUnit selectedUnit;
  final bool isSaving;
  final Failure? error;

  const WeightState({
    this.entries = const [],
    this.trend = const WeightTrendSummary(),
    this.selectedUnit = HealthUnit.kilograms,
    this.isSaving = false,
    this.error,
  });

  WeightState copyWith({
    List<WeightEntry>? entries,
    WeightTrendSummary? trend,
    HealthUnit? selectedUnit,
    bool? isSaving,
    Failure? error,
    bool clearError = false,
  }) {
    return WeightState(
      entries: entries ?? this.entries,
      trend: trend ?? this.trend,
      selectedUnit: selectedUnit ?? this.selectedUnit,
      isSaving: isSaving ?? this.isSaving,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

/// Manages weight logging, unit normalization, edit/delete, trend, and sync.
class WeightController extends StateNotifier<WeightState> {
  final WeightRepository _repository;
  final String _userId;
  final Future<void> Function()? _onTriggerSync;
  StreamSubscription<List<WeightEntry>>? _historySub;

  WeightController({
    required this._repository,
    required this._userId,
    this._onTriggerSync,
  }) : super(const WeightState()) {
    _historySub = _repository.watchHistory(_userId).listen((entries) {
      if (mounted) {
        state = state.copyWith(
          entries: entries,
          trend: WeightTrendSummary.compute(entries),
        );
      }
    });
  }

  void setUnit(HealthUnit unit) {
    if (unit != HealthUnit.kilograms && unit != HealthUnit.pounds) return;
    state = state.copyWith(selectedUnit: unit, clearError: true);
  }

  void clearError() {
    state = state.copyWith(clearError: true);
  }

  Future<bool> addEntry({
    required double value,
    DateTime? recordedAt,
    String? note,
    String? idempotencyKey,
  }) async {
    state = state.copyWith(isSaving: true, clearError: true);
    final res = await _repository.logWeight(
      userId: _userId,
      value: value,
      unit: state.selectedUnit,
      recordedAt: recordedAt,
      note: note,
      idempotencyKey: idempotencyKey,
    );
    if (!mounted) return false;

    return res.fold(
      onSuccess: (_) {
        state = state.copyWith(isSaving: false, clearError: true);
        return true;
      },
      onFailure: (failure) {
        state = state.copyWith(isSaving: false, error: failure);
        return false;
      },
    );
  }

  Future<bool> editEntry({
    required String id,
    required double value,
    HealthUnit? unit,
    DateTime? recordedAt,
    String? note,
  }) async {
    state = state.copyWith(isSaving: true, clearError: true);
    final res = await _repository.updateWeight(
      id: id,
      value: value,
      unit: unit ?? state.selectedUnit,
      recordedAt: recordedAt,
      note: note,
    );
    if (!mounted) return false;

    return res.fold(
      onSuccess: (_) {
        state = state.copyWith(isSaving: false, clearError: true);
        return true;
      },
      onFailure: (failure) {
        state = state.copyWith(isSaving: false, error: failure);
        return false;
      },
    );
  }

  Future<bool> deleteEntry(String id) async {
    state = state.copyWith(isSaving: true, clearError: true);
    final res = await _repository.deleteWeight(id);
    if (!mounted) return false;

    return res.fold(
      onSuccess: (_) {
        state = state.copyWith(isSaving: false, clearError: true);
        return true;
      },
      onFailure: (failure) {
        state = state.copyWith(isSaving: false, error: failure);
        return false;
      },
    );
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

final weightLocalDataSourceProvider = Provider<InMemoryWeightLocalDataSource>((
  ref,
) {
  final ds = InMemoryWeightLocalDataSource();
  ref.onDispose(ds.dispose);
  return ds;
});

final weightRepositoryProvider = Provider<WeightRepository>((ref) {
  final local = ref.watch(weightLocalDataSourceProvider);
  final boundary = ref.watch(supabaseServiceBoundaryProvider);
  final queue = ref.watch(outboxQueueProvider);
  final remote = SupabaseTableRemoteDataSource<WeightEntry>(
    boundary: boundary,
    table: 'health_observations',
    fromJson: WeightEntry.fromJson,
  );
  return LocalFirstWeightRepository(
    local: local,
    remote: remote,
    outboxQueue: queue,
  );
});

final weightControllerProvider =
    StateNotifierProvider<WeightController, WeightState>((ref) {
      final repo = ref.watch(weightRepositoryProvider);
      final userId =
          ref.watch(supabaseAuthGatewayProvider).currentUserId ??
          'local-onboarding-user';
      return WeightController(
        repository: repo,
        userId: userId,
        onTriggerSync: () =>
            ref.read(syncCoordinatorProvider.notifier).syncNow(),
      );
    });
