import 'package:fitkarma/core/sync/repository/syncable_entity.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_timestamp.dart';

enum HabitFrequency {
  daily('Daily'),
  weekdays('Weekdays'),
  weekly('Weekly'),
  custom('Custom');

  final String label;

  const HabitFrequency(this.label);

  static HabitFrequency fromName(String? value) {
    return HabitFrequency.values.firstWhere(
      (e) => e.name == value,
      orElse: () => HabitFrequency.daily,
    );
  }
}

/// Single daily habit check-in record normalized to local calendar date.
class HabitCheckIn {
  final String id;
  final String habitId;
  final DateTime localDate;
  final double completedValue;
  final HealthTimestamp completedAt;
  final String? note;

  HabitCheckIn({
    required this.id,
    required this.habitId,
    required DateTime localDate,
    required this.completedValue,
    required this.completedAt,
    this.note,
  }) : localDate = DateTime.utc(localDate.year, localDate.month, localDate.day);

  Map<String, dynamic> toJson() => {
    'id': id,
    'habit_id': habitId,
    'local_date': localDate.toIso8601String().substring(0, 10),
    'completed_value': completedValue,
    'completed_at': completedAt.toJson(),
    if (note != null && note!.isNotEmpty) 'note': note,
  };

  factory HabitCheckIn.fromJson(Map<String, dynamic> json) {
    return HabitCheckIn(
      id: json['id'] as String,
      habitId: json['habit_id'] as String,
      localDate: DateTime.parse(json['local_date'] as String),
      completedValue: (json['completed_value'] as num).toDouble(),
      completedAt: HealthTimestamp.fromJson(
        json['completed_at'] as Map<String, dynamic>,
      ),
      note: json['note'] as String?,
    );
  }
}

/// Non-spammy, deterministic streak metrics for a habit.
class HabitStreakSummary {
  final int currentStreak;
  final int longestStreak;
  final int totalCheckIns;
  final bool isCompletedToday;

  const HabitStreakSummary({
    required this.currentStreak,
    required this.longestStreak,
    required this.totalCheckIns,
    required this.isCompletedToday,
  });
}

/// Documented `public.habits` entity with check-ins, streaks, and archive support (TASK 032A).
class HabitEntity implements SyncableEntity {
  final String id;
  final String userId;
  final String title;
  final HabitFrequency frequency;
  final double targetValue;
  final String targetUnit;
  final bool isActive;
  final int? reminderHour;
  final int? reminderMinute;
  final List<HabitCheckIn> checkIns;
  final Map<String, dynamic> metadata;
  final bool isDeleted;
  @override
  final int syncVersion;
  @override
  final bool isSynced;
  final DateTime updatedAt;
  @override
  final DateTime? lastSyncedAt;

  const HabitEntity({
    required this.id,
    required this.userId,
    required this.title,
    this.frequency = HabitFrequency.daily,
    this.targetValue = 1.0,
    this.targetUnit = 'session',
    this.isActive = true,
    this.reminderHour,
    this.reminderMinute,
    this.checkIns = const [],
    this.metadata = const {},
    this.isDeleted = false,
    this.syncVersion = 1,
    this.isSynced = false,
    required this.updatedAt,
    this.lastSyncedAt,
  });

  bool get hasReminder => reminderHour != null && reminderMinute != null;

  String? get reminderHm => hasReminder
      ? '${reminderHour!.toString().padLeft(2, '0')}:${reminderMinute!.toString().padLeft(2, '0')}'
      : null;

  /// Computes deterministic streak metrics without punitive/spammy mechanics.
  HabitStreakSummary computeStreaks({DateTime? referenceLocalDate}) {
    final now = referenceLocalDate ?? DateTime.now();
    final today = DateTime.utc(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));

    final uniqueDates = checkIns.map((c) => c.localDate).toSet().toList()
      ..sort((a, b) => b.compareTo(a));

    if (uniqueDates.isEmpty) {
      return const HabitStreakSummary(
        currentStreak: 0,
        longestStreak: 0,
        totalCheckIns: 0,
        isCompletedToday: false,
      );
    }

    final isCompletedToday = uniqueDates.contains(today);

    // Current streak: consecutive days ending today or yesterday.
    var current = 0;
    var cursor = isCompletedToday ? today : yesterday;
    while (uniqueDates.contains(cursor)) {
      current++;
      cursor = cursor.subtract(const Duration(days: 1));
    }

    // Longest streak across all recorded dates.
    var longest = 0;
    var run = 0;
    DateTime? prev;
    for (final d in uniqueDates) {
      if (prev == null || prev.difference(d).inDays == 1) {
        run++;
      } else {
        run = 1;
      }
      if (run > longest) longest = run;
      prev = d;
    }

    return HabitStreakSummary(
      currentStreak: current,
      longestStreak: longest,
      totalCheckIns: uniqueDates.length,
      isCompletedToday: isCompletedToday,
    );
  }

  HabitEntity copyWith({
    String? id,
    String? userId,
    String? title,
    HabitFrequency? frequency,
    double? targetValue,
    String? targetUnit,
    bool? isActive,
    int? reminderHour,
    int? reminderMinute,
    bool clearReminder = false,
    List<HabitCheckIn>? checkIns,
    Map<String, dynamic>? metadata,
    bool? isDeleted,
    int? syncVersion,
    bool? isSynced,
    DateTime? updatedAt,
    DateTime? lastSyncedAt,
  }) {
    return HabitEntity(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      frequency: frequency ?? this.frequency,
      targetValue: targetValue ?? this.targetValue,
      targetUnit: targetUnit ?? this.targetUnit,
      isActive: isActive ?? this.isActive,
      reminderHour: clearReminder ? null : (reminderHour ?? this.reminderHour),
      reminderMinute:
          clearReminder ? null : (reminderMinute ?? this.reminderMinute),
      checkIns: checkIns ?? this.checkIns,
      metadata: metadata ?? this.metadata,
      isDeleted: isDeleted ?? this.isDeleted,
      syncVersion: syncVersion ?? this.syncVersion,
      isSynced: isSynced ?? this.isSynced,
      updatedAt: updatedAt ?? this.updatedAt,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
    );
  }

  @override
  String get syncEntityId => id;

  @override
  DateTime get syncUpdatedAt => updatedAt;

  @override
  Map<String, dynamic> toSyncJson() => {
    'id': id,
    'user_id': userId,
    'title': title,
    'frequency': frequency.name,
    'target_value': targetValue,
    'target_unit': targetUnit,
    'is_active': isActive,
    if (reminderHour != null) 'reminder_hour': reminderHour,
    if (reminderMinute != null) 'reminder_minute': reminderMinute,
    'check_ins': checkIns.map((c) => c.toJson()).toList(),
    'metadata': metadata,
    'is_deleted': isDeleted,
    'sync_version': syncVersion,
    'updated_at': updatedAt.toUtc().toIso8601String(),
  };

  factory HabitEntity.fromJson(Map<String, dynamic> json) {
    final checkInsRaw = (json['check_ins'] as List<dynamic>?) ?? const [];
    return HabitEntity(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      title: json['title'] as String,
      frequency: HabitFrequency.fromName(json['frequency'] as String?),
      targetValue: (json['target_value'] as num?)?.toDouble() ?? 1.0,
      targetUnit: (json['target_unit'] as String?) ?? 'session',
      isActive: (json['is_active'] as bool?) ?? true,
      reminderHour: (json['reminder_hour'] as num?)?.toInt(),
      reminderMinute: (json['reminder_minute'] as num?)?.toInt(),
      checkIns: checkInsRaw
          .map((e) => HabitCheckIn.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
      metadata: Map<String, dynamic>.from(
        (json['metadata'] as Map<String, dynamic>?) ?? const {},
      ),
      isDeleted: (json['is_deleted'] as bool?) ?? false,
      syncVersion: (json['sync_version'] as num?)?.toInt() ?? 1,
      isSynced: (json['is_synced'] as bool?) ?? true,
      updatedAt: DateTime.parse(json['updated_at'] as String).toUtc(),
      lastSyncedAt: json['last_synced_at'] != null
          ? DateTime.parse(json['last_synced_at'] as String).toUtc()
          : null,
    );
  }
}
