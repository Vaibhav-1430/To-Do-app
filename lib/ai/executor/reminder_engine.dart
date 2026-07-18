import '../../models/task.dart';
import '../ai_engine/ai_events.dart';
import '../ai_engine/ai_types.dart';
import 'ai_task_store.dart';
import 'execution_engine.dart';
import 'execution_report.dart';

/// How reminders escalate ahead of the due time.
class ReminderPolicy {
  /// Lead times before the due date for reminders 1..N (must be descending).
  final List<Duration> offsets;

  /// Past-due tasks older than this are considered stale and are not
  /// auto-escalated (prevents surprise executions on app reopen).
  final Duration staleness;

  const ReminderPolicy({
    this.offsets = const [
      Duration(hours: 24),
      Duration(hours: 3),
      Duration(minutes: 30),
    ],
    this.staleness = const Duration(hours: 6),
  });

  int get escalatedStage => offsets.length + 1;
}

/// Drives the workflow:
///   Reminder 1 → Reminder 2 → Reminder 3 → AI evaluation →
///   permission check → execution → verification → completion report.
///
/// The engine is clock-agnostic: callers pass `now`, making the whole flow
/// deterministic and testable. In the app it's ticked by a periodic timer;
/// on a backend it would be ticked by a scheduler.
class ReminderEngine {
  final ReminderPolicy policy;
  final ExecutionEngine _engine;
  final AiTaskStore _store;
  final void Function(AiEvent event)? _emit;

  ReminderEngine({
    this.policy = const ReminderPolicy(),
    required ExecutionEngine engine,
    required AiTaskStore store,
    void Function(AiEvent event)? emit,
  })  : _engine = engine,
        _store = store,
        _emit = emit;

  /// Evaluate all tasks against the clock. Returns the number of actions
  /// taken (reminders fired + escalations).
  Future<int> tick(List<Task> tasks, {DateTime? now}) async {
    final t = now ?? DateTime.now();
    var actions = 0;

    for (final task in List<Task>.of(tasks)) {
      final meta = task.ai;
      if (task.isCompleted || meta == null || task.id == null) continue;
      if (meta.status == AiTaskStatus.awaitingApproval ||
          meta.status == AiTaskStatus.executing ||
          meta.status == AiTaskStatus.executed) {
        continue;
      }
      if (meta.reminderStage >= policy.escalatedStage) continue;

      final due = task.dateTime;

      // --- Past due: escalate to AI evaluation (once, unless stale). -----
      if (!t.isBefore(due)) {
        meta.reminderStage = policy.escalatedStage;
        meta.lastReminderAt = t;
        await _store.saveTaskAi(task);

        final isStale = t.difference(due) > policy.staleness;
        if (!isStale) {
          actions++;
          await _engine.attempt(task,
              method: CompletionMethod.reminderEscalation);
        }
        continue;
      }

      // --- Before due: advance to whichever reminder stage the clock has
      // reached (collapses missed stages into one notification). ----------
      var targetStage = 0;
      for (final offset in policy.offsets) {
        if (!t.isBefore(due.subtract(offset))) targetStage++;
      }

      if (targetStage > meta.reminderStage) {
        meta.reminderStage = targetStage;
        meta.lastReminderAt = t;
        await _store.saveTaskAi(task);
        actions++;
        _emit?.call(ReminderFired(
          taskId: task.id!,
          taskTitle: task.title,
          stage: targetStage,
        ));
      }
    }

    return actions;
  }
}
