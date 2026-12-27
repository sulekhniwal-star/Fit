import 'package:fitkarma/core/errors/failure.dart';
import 'package:fitkarma/core/errors/result.dart';
import 'package:fitkarma/core/services/notification_gateway.dart';
import 'package:fitkarma/core/sync/outbox_models.dart';
import 'package:fitkarma/core/sync/outbox_queue_contract.dart';
import 'package:fitkarma/core/sync/repository/conflict_strategy.dart';
import 'package:fitkarma/core/sync/repository/sync_data_sources.dart';
import 'package:fitkarma/core/sync/repository/synced_repository.dart';
import 'package:fitkarma/features/health_tracking/domain/habits/habit_entity.dart';
import 'package:fitkarma/features/health_tracking/domain/habits/habit_repository.dart';
import 'package:fitkarma/features/health_tracking/domain/habits/habit_validator.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_timestamp.dart';

/// Local-first [HabitRepository] backed by [SyncedRepository] and [IOutboxQueue].
class LocalFirstHabitRepository implements HabitRepository {
  final ILocalSyncDataSource<HabitEntity> _local;
  final IOutboxQueue _outboxQueue;
  final SyncedRepository<HabitEntity> _syncedRepo;
  final NotificationGateway _notificationGateway;
  final DateTime Function() _nowUtc;
  int _idCounter = 0;

  LocalFirstHabitRepository({
    required this._local,
    required IRemoteSyncDataSource<HabitEntity> remote,
    required this._outboxQueue,
    NotificationGateway? notificationGateway,
    DateTime Function()? nowUtc,
  }) : _notificationGateway =
           notificationGateway ?? InMemoryNotificationGateway(),
       _nowUtc = nowUtc ?? (() => DateTime.now().toUtc()),
       _syncedRepo = SyncedRepository<HabitEntity>(
         entityType: 'habits',
         local: _local,
         remote: remote,
         outboxQueue: _outboxQueue,
         conflictStrategy: const TimestampLastWriteWinsStrategy(),
         nowUtc: nowUtc,
       );

  SyncedRepository<HabitEntity> get syncedRepository => _syncedRepo;

  String _nextId(String prefix) {
    _idCounter++;
    return '$prefix-${_nowUtc().microsecondsSinceEpoch}-$_idCounter';
  }

  static List<HabitEntity> _filterAndSort(
    List<HabitEntity> all,
    String userId, {
    required bool includeArchived,
  }) {
    final filtered = all
        .where(
          (e) =>
              !e.isDeleted &&
              e.userId == userId &&
              (includeArchived || e.isActive),
        )
        .toList(growable: false);
    filtered.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return filtered;
  }

  Future<void> _syncReminder(HabitEntity habit) async {
    final reminderId = 'habit_${habit.id}';
    if (habit.isActive && !habit.isDeleted && habit.hasReminder) {
      await _notificationGateway.scheduleDailyReminder(
        NotificationScheduleRequest(
          id: reminderId,
          title: habit.title,
          body: 'Gentle check-in for ${habit.title}',
          hour: habit.reminderHour!,
          minute: habit.reminderMinute!,
          channel: 'habits',
        ),
      );
    } else {
      await _notificationGateway.cancelReminder(reminderId);
    }
  }

  @override
  Future<Result<HabitEntity>> createHabit({
    required String userId,
    required String title,
    HabitFrequency frequency = HabitFrequency.daily,
    double targetValue = 1.0,
    String targetUnit = 'session',
    int? reminderHour,
    int? reminderMinute,
    String? idempotencyKey,
  }) async {
    final validation = HabitValidator.validate(
      userId: userId,
      title: title,
      targetValue: targetValue,
      targetUnit: targetUnit,
      reminderHour: reminderHour,
      reminderMinute: reminderMinute,
    );
    if (validation.isFailure) {
      return Result.failure(validation.failureOrNull!);
    }
    final v = validation.getOrThrow();

    if (idempotencyKey != null && idempotencyKey.trim().isNotEmpty) {
      final existingOp = await _outboxQueue.getByIdempotencyKey(
        idempotencyKey.trim(),
      );
      if (existingOp != null) {
        final existing = await _local.getById(existingOp.entityId);
        if (existing != null && !existing.isDeleted) {
          return Result.success(existing);
        }
        return const Result.failure(
          ConflictFailure(message: 'Duplicate habit request already queued.'),
        );
      }
    }

    final now = _nowUtc();
    final habit = HabitEntity(
      id: _nextId('hab'),
      userId: userId.trim(),
      title: v.title,
      frequency: frequency,
      targetValue: v.targetValue,
      targetUnit: v.targetUnit,
      isActive: true,
      reminderHour: v.reminderHour,
      reminderMinute: v.reminderMinute,
      isSynced: false,
      updatedAt: now,
    );

    final res = await _syncedRepo.saveMutation(
      entity: habit,
      operationType: OutboxOperationType.create,
      idempotencyKey: idempotencyKey?.trim(),
    );
    if (res.isFailure) return Result.failure(res.failureOrNull!);

    await _syncReminder(habit);
    return Result.success(habit);
  }

  @override
  Future<Result<HabitEntity>> updateHabit({
    required String id,
    required String title,
    required HabitFrequency frequency,
    required double targetValue,
    required String targetUnit,
    int? reminderHour,
    int? reminderMinute,
  }) async {
    final existing = await _local.getById(id);
    if (existing == null || existing.isDeleted) {
      return const Result.failure(
        ValidationFailure(message: 'Habit not found.'),
      );
    }

    final validation = HabitValidator.validate(
      userId: existing.userId,
      title: title,
      targetValue: targetValue,
      targetUnit: targetUnit,
      reminderHour: reminderHour,
      reminderMinute: reminderMinute,
    );
    if (validation.isFailure) {
      return Result.failure(validation.failureOrNull!);
    }
    final v = validation.getOrThrow();

    final now = _nowUtc();
    final updated = existing.copyWith(
      title: v.title,
      frequency: frequency,
      targetValue: v.targetValue,
      targetUnit: v.targetUnit,
      reminderHour: v.reminderHour,
      reminderMinute: v.reminderMinute,
      clearReminder: v.reminderHour == null,
      syncVersion: existing.syncVersion + 1,
      isSynced: false,
      updatedAt: now,
    );

    final res = await _syncedRepo.saveMutation(
      entity: updated,
      operationType: OutboxOperationType.update,
    );
    if (res.isFailure) return Result.failure(res.failureOrNull!);

    await _syncReminder(updated);
    return Result.success(updated);
  }

  @override
  Future<Result<HabitEntity>> setArchived(
    String id, {
    required bool archived,
  }) async {
    final existing = await _local.getById(id);
    if (existing == null || existing.isDeleted) {
      return const Result.failure(
        ValidationFailure(message: 'Habit not found.'),
      );
    }

    final now = _nowUtc();
    final updated = existing.copyWith(
      isActive: !archived,
      syncVersion: existing.syncVersion + 1,
      isSynced: false,
      updatedAt: now,
    );

    final res = await _syncedRepo.saveMutation(
      entity: updated,
      operationType: OutboxOperationType.update,
    );
    if (res.isFailure) return Result.failure(res.failureOrNull!);

    await _syncReminder(updated);
    return Result.success(updated);
  }

  @override
  Future<Result<HabitEntity>> checkIn({
    required String id,
    DateTime? localDate,
    double? value,
    String? note,
  }) async {
    final existing = await _local.getById(id);
    if (existing == null || existing.isDeleted) {
      return const Result.failure(
        ValidationFailure(message: 'Habit not found.'),
      );
    }

    final now = _nowUtc();
    final refLocal = localDate ?? DateTime.now();
    final dayKey = DateTime.utc(refLocal.year, refLocal.month, refLocal.day);

    final checkInItem = HabitCheckIn(
      id: _nextId('chk'),
      habitId: existing.id,
      localDate: dayKey,
      completedValue: value ?? existing.targetValue,
      completedAt: HealthTimestamp(
        utcTime: now,
        timezoneOffsetMinutes: refLocal.timeZoneOffset.inMinutes,
      ),
      note: note?.trim().isEmpty == true ? null : note?.trim(),
    );

    // Replace existing check-in for the same localDate (idempotent per day).
    final updatedCheckIns = [
      checkInItem,
      ...existing.checkIns.where((c) => c.localDate != dayKey),
    ]..sort((a, b) => b.localDate.compareTo(a.localDate));

    final updated = existing.copyWith(
      checkIns: updatedCheckIns,
      syncVersion: existing.syncVersion + 1,
      isSynced: false,
      updatedAt: now,
    );

    final res = await _syncedRepo.saveMutation(
      entity: updated,
      operationType: OutboxOperationType.update,
    );
    if (res.isFailure) return Result.failure(res.failureOrNull!);
    return Result.success(updated);
  }

  @override
  Future<Result<List<HabitEntity>>> getHabits(
    String userId, {
    bool includeArchived = false,
  }) async {
    final all = await _local.getAll();
    return Result.success(
      _filterAndSort(all, userId, includeArchived: includeArchived),
    );
  }

  @override
  Stream<List<HabitEntity>> watchHabits(
    String userId, {
    bool includeArchived = false,
  }) {
    return _local.watchAll().map(
      (all) => _filterAndSort(all, userId, includeArchived: includeArchived),
    );
  }

  @override
  Future<Result<MergeReport>> syncFromServer(String userId) {
    return _syncedRepo.fetchAndMerge();
  }
}
