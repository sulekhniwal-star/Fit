import 'package:fitkarma/core/errors/result.dart';
import 'package:fitkarma/core/sync/repository/synced_repository.dart';
import 'package:fitkarma/features/health_tracking/domain/habits/habit_entity.dart';

/// Repository contract for local-first habit tracking (TASK 032A).
abstract interface class HabitRepository {
  Future<Result<HabitEntity>> createHabit({
    required String userId,
    required String title,
    HabitFrequency frequency = HabitFrequency.daily,
    double targetValue = 1.0,
    String targetUnit = 'session',
    int? reminderHour,
    int? reminderMinute,
    String? idempotencyKey,
  });

  Future<Result<HabitEntity>> updateHabit({
    required String id,
    required String title,
    required HabitFrequency frequency,
    required double targetValue,
    required String targetUnit,
    int? reminderHour,
    int? reminderMinute,
  });

  Future<Result<HabitEntity>> setArchived(String id, {required bool archived});

  Future<Result<HabitEntity>> checkIn({
    required String id,
    DateTime? localDate,
    double? value,
    String? note,
  });

  Future<Result<List<HabitEntity>>> getHabits(
    String userId, {
    bool includeArchived = false,
  });

  Stream<List<HabitEntity>> watchHabits(
    String userId, {
    bool includeArchived = false,
  });

  Future<Result<MergeReport>> syncFromServer(String userId);
}
