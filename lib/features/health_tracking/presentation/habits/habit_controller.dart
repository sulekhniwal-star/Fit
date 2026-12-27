import 'dart:async';

import 'package:fitkarma/core/errors/failure.dart';
import 'package:fitkarma/core/providers/app_providers.dart';
import 'package:fitkarma/core/services/notification_gateway.dart';
import 'package:fitkarma/core/sync/repository/sync_data_sources.dart';
import 'package:fitkarma/core/sync/sync_providers.dart';
import 'package:fitkarma/features/health_tracking/data/habit_local_data_source.dart';
import 'package:fitkarma/features/health_tracking/data/local_first_habit_repository.dart';
import 'package:fitkarma/features/health_tracking/domain/habits/habit_entity.dart';
import 'package:fitkarma/features/health_tracking/domain/habits/habit_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

class HabitState {
  final List<HabitEntity> habits;
  final HabitFrequency selectedFrequency;
  final bool showArchived;
  final bool isLoading;
  final Failure? error;

  const HabitState({
    this.habits = const [],
    this.selectedFrequency = HabitFrequency.daily,
    this.showArchived = false,
    this.isLoading = false,
    this.error,
  });

  HabitState copyWith({
    List<HabitEntity>? habits,
    HabitFrequency? selectedFrequency,
    bool? showArchived,
    bool? isLoading,
    Failure? error,
    bool clearError = false,
  }) {
    return HabitState(
      habits: habits ?? this.habits,
      selectedFrequency: selectedFrequency ?? this.selectedFrequency,
      showArchived: showArchived ?? this.showArchived,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

/// Manages local-first habit CRUD, check-ins, streaks, archive, and sync.
class HabitController extends StateNotifier<HabitState> {
  final HabitRepository _repository;
  final String _userId;
  final Future<void> Function()? _onTriggerSync;
  StreamSubscription<List<HabitEntity>>? _sub;

  HabitController({
    required this._repository,
    required this._userId,
    this._onTriggerSync,
  }) : super(const HabitState()) {
    _subscribe();
  }

  void _subscribe() {
    _sub?.cancel();
    _sub = _repository
        .watchHabits(_userId, includeArchived: state.showArchived)
        .listen((habits) {
          if (!mounted) return;
          state = state.copyWith(habits: habits);
        });
  }

  void setFrequency(HabitFrequency freq) {
    state = state.copyWith(selectedFrequency: freq, clearError: true);
  }

  void toggleShowArchived() {
    state = state.copyWith(showArchived: !state.showArchived);
    _subscribe();
  }

  void clearError() {
    if (state.error != null) {
      state = state.copyWith(clearError: true);
    }
  }

  static (int?, int?)? parseReminder(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return (null, null);
    final parts = trimmed.split(':');
    if (parts.length != 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return null;
    return (h, m);
  }

  Future<bool> createHabit({
    required String title,
    double targetValue = 1.0,
    String targetUnit = 'session',
    String reminderRaw = '',
  }) async {
    final reminder = parseReminder(reminderRaw);
    if (reminder == null) {
      state = state.copyWith(
        error: const ValidationFailure(
          message: 'Enter reminder in HH:MM format (e.g. 08:30) or leave blank.',
        ),
      );
      return false;
    }

    state = state.copyWith(isLoading: true, clearError: true);
    final res = await _repository.createHabit(
      userId: _userId,
      title: title,
      frequency: state.selectedFrequency,
      targetValue: targetValue,
      targetUnit: targetUnit,
      reminderHour: reminder.$1,
      reminderMinute: reminder.$2,
    );
    if (!mounted) return false;
    if (res.isFailure) {
      state = state.copyWith(isLoading: false, error: res.failureOrNull);
      return false;
    }
    state = state.copyWith(isLoading: false, clearError: true);
    return true;
  }

  Future<bool> editHabit({
    required HabitEntity habit,
    required String title,
    required double targetValue,
    required String targetUnit,
    String reminderRaw = '',
  }) async {
    final reminder = parseReminder(reminderRaw);
    if (reminder == null) {
      state = state.copyWith(
        error: const ValidationFailure(
          message: 'Enter reminder in HH:MM format (e.g. 08:30) or leave blank.',
        ),
      );
      return false;
    }

    final res = await _repository.updateHabit(
      id: habit.id,
      title: title,
      frequency: habit.frequency,
      targetValue: targetValue,
      targetUnit: targetUnit,
      reminderHour: reminder.$1,
      reminderMinute: reminder.$2,
    );
    if (!mounted) return false;
    if (res.isFailure) {
      state = state.copyWith(error: res.failureOrNull);
      return false;
    }
    state = state.copyWith(clearError: true);
    return true;
  }

  Future<void> checkIn(String id) async {
    final res = await _repository.checkIn(id: id);
    if (!mounted) return;
    if (res.isFailure) {
      state = state.copyWith(error: res.failureOrNull);
    }
  }

  Future<void> setArchived(String id, {required bool archived}) async {
    final res = await _repository.setArchived(id, archived: archived);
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
    _sub?.cancel();
    super.dispose();
  }
}

final notificationGatewayProvider = Provider<NotificationGateway>(
  (ref) => InMemoryNotificationGateway(),
);

final habitLocalDataSourceProvider = Provider<InMemoryHabitLocalDataSource>((
  ref,
) {
  final ds = InMemoryHabitLocalDataSource();
  ref.onDispose(ds.dispose);
  return ds;
});

final habitRepositoryProvider = Provider<HabitRepository>((ref) {
  final local = ref.watch(habitLocalDataSourceProvider);
  final boundary = ref.watch(supabaseServiceBoundaryProvider);
  final queue = ref.watch(outboxQueueProvider);
  final notifications = ref.watch(notificationGatewayProvider);
  final remote = SupabaseTableRemoteDataSource<HabitEntity>(
    boundary: boundary,
    table: 'habits',
    fromJson: HabitEntity.fromJson,
  );
  return LocalFirstHabitRepository(
    local: local,
    remote: remote,
    outboxQueue: queue,
    notificationGateway: notifications,
  );
});

final habitControllerProvider =
    StateNotifierProvider<HabitController, HabitState>((ref) {
      final repo = ref.watch(habitRepositoryProvider);
      final userId =
          ref.watch(supabaseAuthGatewayProvider).currentUserId ??
          'local-onboarding-user';
      return HabitController(
        repository: repo,
        userId: userId,
        onTriggerSync: () =>
            ref.read(syncCoordinatorProvider.notifier).syncNow(),
      );
    });
