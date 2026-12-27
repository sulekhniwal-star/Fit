import 'package:fitkarma/core/errors/result.dart';

/// Request to schedule a single daily local reminder.
class NotificationScheduleRequest {
  final String id;
  final String title;
  final String body;
  final int hour;
  final int minute;
  final String channel;

  const NotificationScheduleRequest({
    required this.id,
    required this.title,
    required this.body,
    required this.hour,
    required this.minute,
    required this.channel,
  });
}

/// Platform-neutral notification interface for opt-in reminders (TASK 032A / 086).
abstract interface class NotificationGateway {
  Future<Result<void>> scheduleDailyReminder(
    NotificationScheduleRequest request,
  );

  Future<Result<void>> cancelReminder(String id);

  Future<Result<List<String>>> getScheduledReminderIds();
}

/// Default in-memory notification gateway for local/offline & test execution.
class InMemoryNotificationGateway implements NotificationGateway {
  final Map<String, NotificationScheduleRequest> _scheduled = {};

  @override
  Future<Result<void>> scheduleDailyReminder(
    NotificationScheduleRequest request,
  ) async {
    _scheduled[request.id] = request;
    return const Result.success(null);
  }

  @override
  Future<Result<void>> cancelReminder(String id) async {
    _scheduled.remove(id);
    return const Result.success(null);
  }

  @override
  Future<Result<List<String>>> getScheduledReminderIds() async {
    return Result.success(_scheduled.keys.toList(growable: false));
  }
}
