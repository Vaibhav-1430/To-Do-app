import 'dart:async';

import '../../models/task.dart';
import '../decision_engine/decision.dart';
import '../decision_engine/decision_engine.dart';
import '../decision_engine/recommendation_engine.dart';
import '../execution/notifications/notification_service.dart';
import '../memory/ai_memory_service.dart';
import '../permissions/execution_permission.dart';
import '../scheduler/execution_queue.dart';

/// Actions the observer can take, injected so it never reaches for globals and
/// stays unit-testable. Each callback is a seam the app wires to real effects
/// (persist a task, enqueue an execution, etc.).
class ObserverHooks {
  final List<Task> Function() tasks;
  final Future<void> Function(Task task) persistTask;
  final void Function(Task task, JobPriority priority) enqueueExecution;

  const ObserverHooks({
    required this.tasks,
    required this.persistTask,
    required this.enqueueExecution,
  });
}

/// The proactive brain. On each tick it examines every task, runs the
/// [DecisionEngine], and carries out the decision — firing intelligent
/// notifications, enqueuing eligible executions, producing recommendations,
/// and rescheduling ignored tasks. It NEVER performs sensitive actions
/// itself: execution only happens for Auto-permission tasks (via the queue,
/// which is still permission-gated by the engine); everything else asks or
/// escalates.
///
/// Clock-agnostic ([tick] takes `now`) so behavior is deterministic and
/// testable. The app drives it on a timer; a backend would drive it from a
/// scheduler.
class BackgroundObserver {
  final DecisionEngine _decisions;
  final RecommendationEngine _recommendations;
  final NotificationService _notifications;
  final AiMemoryService _memory;
  final ObserverHooks _hooks;
  final Duration interval;

  Timer? _timer;
  bool _ticking = false;

  BackgroundObserver({
    required DecisionEngine decisions,
    required RecommendationEngine recommendations,
    required NotificationService notifications,
    required AiMemoryService memory,
    required ObserverHooks hooks,
    this.interval = const Duration(minutes: 2),
  })  : _decisions = decisions,
        _recommendations = recommendations,
        _notifications = notifications,
        _memory = memory,
        _hooks = hooks;

  void start() {
    _timer ??= Timer.periodic(interval, (_) => tick());
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  /// One observation pass. Returns the decisions taken (for tests/telemetry).
  Future<List<Decision>> tick({DateTime? now}) async {
    if (_ticking) return const [];
    _ticking = true;
    final taken = <Decision>[];
    try {
      final t = now ?? DateTime.now();
      final ctx = DecisionContext(now: t, memory: _memory.snapshot);

      // Memory-derived recommendations (peak hours, delay patterns).
      _recommendations.refreshFromMemory(_memory.snapshot, _hooks.tasks());

      for (final task in _hooks.tasks()) {
        if (task.isCompleted || task.isLocked) continue;
        final decision = _decisions.decide(task, ctx);
        if (!decision.isActionable) continue;
        await _act(task, decision);
        taken.add(decision);
      }
    } finally {
      _ticking = false;
    }
    return taken;
  }

  Future<void> _act(Task task, Decision decision) async {
    switch (decision.action) {
      case DecisionAction.remind:
      case DecisionAction.escalate:
        await _notifications.show(
          title: decision.action == DecisionAction.escalate
              ? '⚠️ ${task.title}'
              : 'Reminder',
          body: decision.reason,
        );
        task.ignoredReminderCount++; // assume ignored until completed
        await _hooks.persistTask(task);

      case DecisionAction.execute:
        // Only reached for Auto-permission tasks; the queue + engine still
        // enforce the permission. Priority scales with urgency.
        _hooks.enqueueExecution(
          task,
          task.priority == TaskPriority.urgent
              ? JobPriority.urgent
              : JobPriority.high,
        );

      case DecisionAction.reschedule:
        if (decision.proposedTime != null) {
          task.dateTime = decision.proposedTime!;
          task.ignoredReminderCount = 0;
          await _hooks.persistTask(task);
          await _notifications.show(
            title: 'AI reorganized your schedule',
            body: decision.reason,
          );
          _recommendations.add(decision.reason, 'reschedule', taskId: task.id);
        }

      case DecisionAction.recommend:
        final kind = decision.data['kind']?.toString() ?? 'general';
        _recommendations.add(decision.reason, kind, taskId: task.id);

      case DecisionAction.askUser:
        _recommendations.add(decision.reason, 'ask', taskId: task.id);
        await _notifications.show(
          title: 'HoneyDo needs a decision',
          body: decision.reason,
        );

      case DecisionAction.delay:
      case DecisionAction.none:
        break;
    }
  }

  /// Convenience predicate used by the app: is this task eligible for fully
  /// autonomous execution right now? (Security gate mirrored for the UI.)
  static bool isAutoEligible(Task task) =>
      task.executionPermission == ExecutionPermission.autoAllowed;
}
