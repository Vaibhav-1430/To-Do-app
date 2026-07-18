import '../../models/task.dart';

/// Regenerates the next instance of a recurring task when it completes.
class RecurrenceService {
  const RecurrenceService();

  /// If [completed] recurs, build the next instance (fresh, incomplete, due at
  /// the next occurrence). Returns null for one-off tasks. Does not persist.
  Task? nextInstance(Task completed) {
    if (!completed.recurrence.isRecurring) return null;

    final nextDue = completed.recurrence.nextAfter(completed.dateTime);
    DateTime? nextReminder;
    if (completed.reminder != null) {
      final lead = completed.dateTime.difference(completed.reminder!);
      nextReminder = nextDue.subtract(lead);
    }

    return Task(
      title: completed.title,
      description: completed.description,
      dateTime: nextDue,
      priority: completed.priority,
      tags: List.of(completed.tags),
      estimatedMinutes: completed.estimatedMinutes,
      reminder: nextReminder,
      executionPermission: completed.executionPermission,
      recurrence: completed.recurrence,
      // Fresh instance — no carried-over subtask completion or ignore counts.
    );
  }
}
