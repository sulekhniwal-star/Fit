import 'dart:async';

import 'package:fitkarma/core/errors/failure.dart';
import 'package:fitkarma/core/providers/app_providers.dart';
import 'package:fitkarma/core/sync/repository/sync_data_sources.dart';
import 'package:fitkarma/core/sync/sync_providers.dart';
import 'package:fitkarma/features/health_tracking/data/local_first_sleep_repository.dart';
import 'package:fitkarma/features/health_tracking/data/sleep_local_data_source.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_timestamp.dart';
import 'package:fitkarma/features/health_tracking/domain/sleep/sleep_entry.dart';
import 'package:fitkarma/features/health_tracking/domain/sleep/sleep_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

class SleepState {
  final List<SleepEntry> entries;
  final SleepSummary summary;
  final bool isLoading;
  final Failure? error;

  const SleepState({
    this.entries = const [],
    this.summary = const SleepSummary(),
    this.isLoading = false,
    this.error,
  });

  SleepState copyWith({
    List<SleepEntry>? entries,
    SleepSummary? summary,
    bool? isLoading,
    Failure? error,
    bool clearError = false,
  }) {
    return SleepState(
      entries: entries ?? this.entries,
      summary: summary ?? this.summary,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

/// Manages local-first nightly sleep logging, stages, readiness, edit/delete, and sync.
class SleepController extends StateNotifier<SleepState> {
  final SleepRepository _repository;
  final String _userId;
  final Future<void> Function()? _onTriggerSync;
  final DateTime Function() _nowLocal;
  StreamSubscription<List<SleepEntry>>? _historySub;

  SleepController({
    required this._repository,
    required this._userId,
    this._onTriggerSync,
    DateTime Function()? nowLocal,
  }) : _nowLocal = nowLocal ?? DateTime.now,
       super(const SleepState()) {
    _historySub = _repository.watchNightlyHistory(_userId).listen((entries) {
      if (!mounted) return;
      state = state.copyWith(
        entries: entries,
        summary: SleepSummary.fromEntries(entries),
      );
    });
  }

  void clearError() {
    if (state.error != null) {
      state = state.copyWith(clearError: true);
    }
  }

  /// Parses `HH:mm` into `(hour, minute)` or returns null if invalid.
  static (int, int)? parseHourMinute(String raw) {
    final parts = raw.trim().split(':');
    if (parts.length != 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null || h < 0 || h > 23 || m < 0 || m > 59) {
      return null;
    }
    return (h, m);
  }

  Future<bool> logSleepFromClockInputs({
    required String bedtimeHm,
    required String wakeTimeHm,
    DateTime? wakeDateLocal,
    int? timezoneOffsetMinutes,
    double deepMinutes = 0,
    double remMinutes = 0,
    double lightMinutes = 0,
    double awakeMinutes = 0,
    double? sleepScore,
    int? recoveryScore,
    int? qualityRating,
    String? note,
  }) async {
    final bed = parseHourMinute(bedtimeHm);
    final wake = parseHourMinute(wakeTimeHm);
    if (bed == null || wake == null) {
      state = state.copyWith(
        error: const ValidationFailure(
          message: 'Enter bedtime and wake time in HH:MM format (e.g. 23:00).',
        ),
      );
      return false;
    }

    final localNow = wakeDateLocal ?? _nowLocal();
    final offset = timezoneOffsetMinutes ?? localNow.timeZoneOffset.inMinutes;
    final range = SleepEntry.resolveOvernightRange(
      wakeDateLocal: localNow,
      bedHour: bed.$1,
      bedMinute: bed.$2,
      wakeHour: wake.$1,
      wakeMinute: wake.$2,
      timezoneOffsetMinutes: offset,
    );

    return logSleepRange(
      bedtime: range.start,
      wakeTime: range.end,
      deepMinutes: deepMinutes,
      remMinutes: remMinutes,
      lightMinutes: lightMinutes,
      awakeMinutes: awakeMinutes,
      sleepScore: sleepScore,
      recoveryScore: recoveryScore,
      qualityRating: qualityRating,
      note: note,
    );
  }

  Future<bool> logSleepRange({
    required HealthTimestamp bedtime,
    required HealthTimestamp wakeTime,
    double deepMinutes = 0,
    double remMinutes = 0,
    double lightMinutes = 0,
    double awakeMinutes = 0,
    double? sleepScore,
    int? recoveryScore,
    int? qualityRating,
    String? note,
    String? idempotencyKey,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    final res = await _repository.logSleep(
      userId: _userId,
      bedtime: bedtime,
      wakeTime: wakeTime,
      deepMinutes: deepMinutes,
      remMinutes: remMinutes,
      lightMinutes: lightMinutes,
      awakeMinutes: awakeMinutes,
      sleepScore: sleepScore,
      recoveryScore: recoveryScore,
      qualityRating: qualityRating,
      note: note,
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

  Future<bool> editEntry({
    required SleepEntry entry,
    required String bedtimeHm,
    required String wakeTimeHm,
    int? recoveryScore,
  }) async {
    final bed = parseHourMinute(bedtimeHm);
    final wake = parseHourMinute(wakeTimeHm);
    if (bed == null || wake == null) {
      state = state.copyWith(
        error: const ValidationFailure(
          message: 'Enter bedtime and wake time in HH:MM format (e.g. 23:00).',
        ),
      );
      return false;
    }

    final offset = entry.bedtimeRange.end.timezoneOffsetMinutes;
    final range = SleepEntry.resolveOvernightRange(
      wakeDateLocal: entry.sleepDate,
      bedHour: bed.$1,
      bedMinute: bed.$2,
      wakeHour: wake.$1,
      wakeMinute: wake.$2,
      timezoneOffsetMinutes: offset,
    );

    final res = await _repository.updateSleep(
      id: entry.id,
      bedtime: range.start,
      wakeTime: range.end,
      deepMinutes: entry.sleep.deepMinutes,
      remMinutes: entry.sleep.remMinutes,
      lightMinutes: entry.sleep.lightMinutes,
      awakeMinutes: entry.sleep.awakeMinutes,
      sleepScore: entry.sleep.sleepScore,
      recoveryScore: recoveryScore ?? entry.recoveryScore,
      qualityRating: entry.qualityRating,
      note: entry.note,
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
    final res = await _repository.deleteSleep(id);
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

final sleepLocalDataSourceProvider = Provider<InMemorySleepLocalDataSource>((
  ref,
) {
  final ds = InMemorySleepLocalDataSource();
  ref.onDispose(ds.dispose);
  return ds;
});

final sleepRepositoryProvider = Provider<SleepRepository>((ref) {
  final local = ref.watch(sleepLocalDataSourceProvider);
  final boundary = ref.watch(supabaseServiceBoundaryProvider);
  final queue = ref.watch(outboxQueueProvider);
  final remote = SupabaseTableRemoteDataSource<SleepEntry>(
    boundary: boundary,
    table: 'sleep_recovery_logs',
    fromJson: SleepEntry.fromJson,
  );
  return LocalFirstSleepRepository(
    local: local,
    remote: remote,
    outboxQueue: queue,
  );
});

final sleepControllerProvider =
    StateNotifierProvider<SleepController, SleepState>((ref) {
      final repo = ref.watch(sleepRepositoryProvider);
      final userId =
          ref.watch(supabaseAuthGatewayProvider).currentUserId ??
          'local-onboarding-user';
      return SleepController(
        repository: repo,
        userId: userId,
        onTriggerSync: () =>
            ref.read(syncCoordinatorProvider.notifier).syncNow(),
      );
    });
