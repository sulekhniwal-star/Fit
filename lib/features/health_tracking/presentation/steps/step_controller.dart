import 'dart:async';

import 'package:fitkarma/core/errors/failure.dart';
import 'package:fitkarma/core/providers/app_providers.dart';
import 'package:fitkarma/core/sync/repository/sync_data_sources.dart';
import 'package:fitkarma/core/sync/sync_providers.dart';
import 'package:fitkarma/features/health_tracking/data/local_first_step_repository.dart';
import 'package:fitkarma/features/health_tracking/data/step_local_data_source.dart';
import 'package:fitkarma/features/health_tracking/domain/steps/step_entry.dart';
import 'package:fitkarma/features/health_tracking/domain/steps/step_provider_gateway.dart';
import 'package:fitkarma/features/health_tracking/domain/steps/step_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

class StepState {
  final DailyStepSummary? todaySummary;
  final List<DailyStepSummary> historicalDays;
  final int dailyGoal;
  final bool isSaving;
  final bool isSyncingProvider;
  final Failure? error;

  const StepState({
    this.todaySummary,
    this.historicalDays = const [],
    this.dailyGoal = 8000,
    this.isSaving = false,
    this.isSyncingProvider = false,
    this.error,
  });

  int get todayTotalSteps => todaySummary?.totalSteps ?? 0;

  StepState copyWith({
    DailyStepSummary? todaySummary,
    bool clearToday = false,
    List<DailyStepSummary>? historicalDays,
    int? dailyGoal,
    bool? isSaving,
    bool? isSyncingProvider,
    Failure? error,
    bool clearError = false,
  }) {
    return StepState(
      todaySummary: clearToday ? null : (todaySummary ?? this.todaySummary),
      historicalDays: historicalDays ?? this.historicalDays,
      dailyGoal: dailyGoal ?? this.dailyGoal,
      isSaving: isSaving ?? this.isSaving,
      isSyncingProvider: isSyncingProvider ?? this.isSyncingProvider,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

/// Manages daily step totals, historical days, manual fallback, and sync.
class StepController extends StateNotifier<StepState> {
  final StepRepository _repository;
  final String _userId;
  final StepHealthProviderGateway? _providerGateway;
  final Future<void> Function()? _onTriggerSync;
  final DateTime Function() _nowUtc;
  StreamSubscription<List<DailyStepSummary>>? _summariesSub;

  StepController({
    required this._repository,
    required this._userId,
    this._providerGateway,
    this._onTriggerSync,
    DateTime Function()? nowUtc,
  }) : _nowUtc = nowUtc ?? (() => DateTime.now().toUtc()),
       super(const StepState()) {
    _summariesSub = _repository
        .watchDailySummaries(_userId, dailyGoal: state.dailyGoal)
        .listen((summaries) {
          if (!mounted) return;
          final now = _nowUtc();
          final today = DateTime.utc(now.year, now.month, now.day);
          DailyStepSummary? todaySummary;
          for (final s in summaries) {
            if (s.localDate == today) {
              todaySummary = s;
              break;
            }
          }
          state = state.copyWith(
            todaySummary: todaySummary,
            clearToday: todaySummary == null,
            historicalDays: summaries,
          );
        });
  }

  void clearError() => state = state.copyWith(clearError: true);

  Future<bool> logManualSteps({
    required int stepCount,
    DateTime? date,
    String? idempotencyKey,
  }) async {
    state = state.copyWith(isSaving: true, clearError: true);
    final res = await _repository.logManualSteps(
      userId: _userId,
      stepCount: stepCount,
      date: date,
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

  Future<void> deleteEntry(String id) async {
    await _repository.deleteStepEntry(id);
  }

  Future<void> importFromProviderIfAvailable() async {
    final gateway = _providerGateway;
    if (gateway == null) return;
    if (!await gateway.isAvailable() || !await gateway.hasPermission()) return;

    state = state.copyWith(isSyncingProvider: true, clearError: true);
    final end = _nowUtc();
    final start = end.subtract(const Duration(days: 7));
    final fetched = await gateway.fetchStepsForRange(
      userId: _userId,
      startUtc: start,
      endUtc: end,
    );
    if (!mounted) return;

    await fetched.fold(
      onSuccess: (entries) async {
        await _repository.importProviderSteps(
          userId: _userId,
          entries: entries,
        );
        if (mounted) {
          state = state.copyWith(isSyncingProvider: false);
        }
      },
      onFailure: (failure) async {
        if (mounted) {
          state = state.copyWith(isSyncingProvider: false, error: failure);
        }
      },
    );
  }

  Future<void> syncNow() async {
    await importFromProviderIfAvailable();
    await _onTriggerSync?.call();
    await _repository.syncFromServer(_userId);
  }

  @override
  void dispose() {
    _summariesSub?.cancel();
    super.dispose();
  }
}

final stepLocalDataSourceProvider = Provider<InMemoryStepLocalDataSource>((
  ref,
) {
  final ds = InMemoryStepLocalDataSource();
  ref.onDispose(ds.dispose);
  return ds;
});

/// Overridable provider for Health Connect / Apple Health step gateway.
/// Remains null until platform health integrations are implemented.
final stepProviderGatewayProvider = Provider<StepHealthProviderGateway?>(
  (ref) => null,
);

final stepRepositoryProvider = Provider<StepRepository>((ref) {
  final local = ref.watch(stepLocalDataSourceProvider);
  final boundary = ref.watch(supabaseServiceBoundaryProvider);
  final queue = ref.watch(outboxQueueProvider);
  final remote = SupabaseTableRemoteDataSource<StepEntry>(
    boundary: boundary,
    table: 'health_observations',
    fromJson: StepEntry.fromJson,
  );
  return LocalFirstStepRepository(
    local: local,
    remote: remote,
    outboxQueue: queue,
  );
});

final stepControllerProvider =
    StateNotifierProvider<StepController, StepState>((ref) {
      final repo = ref.watch(stepRepositoryProvider);
      final gateway = ref.watch(stepProviderGatewayProvider);
      final userId =
          ref.watch(supabaseAuthGatewayProvider).currentUserId ??
          'local-onboarding-user';
      return StepController(
        repository: repo,
        userId: userId,
        providerGateway: gateway,
        onTriggerSync: () =>
            ref.read(syncCoordinatorProvider.notifier).syncNow(),
      );
    });
