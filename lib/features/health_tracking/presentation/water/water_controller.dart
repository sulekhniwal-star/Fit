import 'dart:async';

import 'package:fitkarma/core/errors/failure.dart';
import 'package:fitkarma/core/providers/app_providers.dart';
import 'package:fitkarma/core/sync/repository/sync_data_sources.dart';
import 'package:fitkarma/core/sync/sync_providers.dart';
import 'package:fitkarma/features/health_tracking/data/local_first_water_repository.dart';
import 'package:fitkarma/features/health_tracking/data/water_local_data_source.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_unit.dart';
import 'package:fitkarma/features/health_tracking/domain/water/water_entry.dart';
import 'package:fitkarma/features/health_tracking/domain/water/water_repository.dart';
import 'package:fitkarma/features/health_tracking/domain/water/water_validator.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

class WaterState {
  final List<WaterEntry> entries;
  final DailyWaterSummary? todaySummary;
  final int goalMl;
  final HealthUnit selectedUnit;
  final bool isLoading;
  final Failure? error;

  const WaterState({
    this.entries = const [],
    this.todaySummary,
    this.goalMl = 2500,
    this.selectedUnit = HealthUnit.milliliters,
    this.isLoading = false,
    this.error,
  });

  int get todayTotalMl => todaySummary?.totalMl ?? 0;

  double get progressRatio =>
      goalMl <= 0 ? 0.0 : (todayTotalMl / goalMl).clamp(0.0, 1.0);

  WaterState copyWith({
    List<WaterEntry>? entries,
    DailyWaterSummary? todaySummary,
    bool clearTodaySummary = false,
    int? goalMl,
    HealthUnit? selectedUnit,
    bool? isLoading,
    Failure? error,
    bool clearError = false,
  }) {
    return WaterState(
      entries: entries ?? this.entries,
      todaySummary:
          clearTodaySummary ? null : (todaySummary ?? this.todaySummary),
      goalMl: goalMl ?? this.goalMl,
      selectedUnit: selectedUnit ?? this.selectedUnit,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

/// Manages local-first water tracking, quick-add, custom amounts, goal, and sync.
class WaterController extends StateNotifier<WaterState> {
  final WaterRepository _repository;
  final String _userId;
  final Future<void> Function()? _onTriggerSync;
  final DateTime Function() _nowLocal;
  StreamSubscription<List<WaterEntry>>? _historySub;

  WaterController({
    required this._repository,
    required this._userId,
    this._onTriggerSync,
    DateTime Function()? nowLocal,
  }) : _nowLocal = nowLocal ?? DateTime.now,
       super(const WaterState()) {
    _historySub = _repository.watchHistory(_userId).listen((entries) {
      if (!mounted) return;
      _recomputeState(entries, state.goalMl);
    });
  }

  void _recomputeState(List<WaterEntry> entries, int goalMl) {
    final now = _nowLocal();
    final todayKey = DateTime.utc(now.year, now.month, now.day);
    final summaries = DailyWaterSummary.aggregateByDay(entries, goalMl: goalMl);
    DailyWaterSummary? today;
    for (final s in summaries) {
      if (s.localDate == todayKey) {
        today = s;
        break;
      }
    }
    state = state.copyWith(
      entries: entries,
      todaySummary: today,
      clearTodaySummary: today == null,
      goalMl: goalMl,
    );
  }

  void setUnit(HealthUnit unit) {
    if (unit != HealthUnit.milliliters && unit != HealthUnit.liters) return;
    state = state.copyWith(selectedUnit: unit, clearError: true);
  }

  bool setGoalMl(int goalMl) {
    final res = WaterValidator.validateGoalMl(goalMl);
    if (res.isFailure) {
      state = state.copyWith(error: res.failureOrNull);
      return false;
    }
    _recomputeState(state.entries, res.getOrThrow());
    state = state.copyWith(clearError: true);
    return true;
  }

  void clearError() {
    if (state.error != null) {
      state = state.copyWith(clearError: true);
    }
  }

  Future<bool> quickAddMl(int ml) {
    return addAmount(amount: ml.toDouble(), unit: HealthUnit.milliliters);
  }

  Future<bool> addCustomAmount(double amount) {
    return addAmount(amount: amount, unit: state.selectedUnit);
  }

  Future<bool> addAmount({
    required double amount,
    required HealthUnit unit,
    String? idempotencyKey,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    final res = await _repository.logWater(
      userId: _userId,
      amount: amount,
      unit: unit,
      idempotencyKey: idempotencyKey,
    );
    if (!mounted) return false;
    if (res.isFailure) {
      state = state.copyWith(isLoading: false, error: res.failureOrNull);
      return false;
    }
    state = state.copyWith(isLoading: false, clearError: true);
    return true;
  }

  Future<void> deleteEntry(String id) async {
    final res = await _repository.deleteWater(id);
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

final waterLocalDataSourceProvider = Provider<InMemoryWaterLocalDataSource>((
  ref,
) {
  final ds = InMemoryWaterLocalDataSource();
  ref.onDispose(ds.dispose);
  return ds;
});

final waterRepositoryProvider = Provider<WaterRepository>((ref) {
  final local = ref.watch(waterLocalDataSourceProvider);
  final boundary = ref.watch(supabaseServiceBoundaryProvider);
  final queue = ref.watch(outboxQueueProvider);
  final remote = SupabaseTableRemoteDataSource<WaterEntry>(
    boundary: boundary,
    table: 'health_observations',
    fromJson: WaterEntry.fromJson,
  );
  return LocalFirstWaterRepository(
    local: local,
    remote: remote,
    outboxQueue: queue,
  );
});

final waterControllerProvider =
    StateNotifierProvider<WaterController, WaterState>((ref) {
      final repo = ref.watch(waterRepositoryProvider);
      final userId =
          ref.watch(supabaseAuthGatewayProvider).currentUserId ??
          'local-onboarding-user';
      return WaterController(
        repository: repo,
        userId: userId,
        onTriggerSync: () =>
            ref.read(syncCoordinatorProvider.notifier).syncNow(),
      );
    });
