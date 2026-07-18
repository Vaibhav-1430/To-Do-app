import 'dart:async';

import '../../models/task.dart';
import '../ai_engine/ai_events.dart';
import '../executor/execution_report.dart';
import '../executor/reminder_engine.dart';
import 'notifications/notification_service.dart';

/// Coordinates autonomous execution in the background.
///
/// Responsibilities (per the brief):
///  - monitor reminders (ticks the [ReminderEngine] on a timer),
///  - let eligible executions launch (the reminder engine escalates to the
///    execution engine, which enforces permissions),
///  - surface results as local notifications,
///  - (persistence + retries are handled by the execution engine + store).
///
/// It never bypasses the permission system — it only drives the clock and
/// translates AI events into user-facing notifications.
class BackgroundExecutionManager {
  final ReminderEngine _reminders;
  final NotificationService _notifications;
  final Stream<AiEvent> _events;
  final List<Task> Function() _taskSource;
  final Duration interval;

  StreamSubscription<AiEvent>? _sub;
  Timer? _ticker;
  bool _ticking = false;
  bool _started = false;

  BackgroundExecutionManager({
    required ReminderEngine reminders,
    required NotificationService notifications,
    required Stream<AiEvent> events,
    required List<Task> Function() taskSource,
    this.interval = const Duration(minutes: 1),
  })  : _reminders = reminders,
        _notifications = notifications,
        _events = events,
        _taskSource = taskSource;

  /// Begin monitoring. Idempotent.
  Future<void> start() async {
    if (_started) return;
    _started = true;
    await _notifications.init();
    _sub = _events.listen(_onEvent);
    _ticker = Timer.periodic(interval, (_) => tick());
  }

  Future<void> stop() async {
    await _sub?.cancel();
    _ticker?.cancel();
    _sub = null;
    _ticker = null;
    _started = false;
  }

  /// One reminder-engine pass. Public so it can be triggered on app resume
  /// or driven deterministically in tests.
  Future<void> tick({DateTime? now}) async {
    if (_ticking) return;
    final tasks = _taskSource();
    if (tasks.isEmpty) return;
    _ticking = true;
    try {
      await _reminders.tick(tasks, now: now);
    } finally {
      _ticking = false;
    }
  }

  void _onEvent(AiEvent event) {
    switch (event) {
      case ExecutionCompleted(:final report):
        _notifyExecution(report);
      case ReminderFired(:final taskTitle, :final stage):
        _notifications.show(
          title: 'Reminder ($stage/3)',
          body: '"$taskTitle" is coming up.',
          payload: 'reminder',
        );
      case ApprovalRequested(:final taskTitle, :final agentName):
        _notifications.show(
          title: '$agentName is ready',
          body: 'Approve execution for "$taskTitle"?',
          payload: 'approval',
        );
      case TaskAnalyzed():
      case MemoryUpdated():
        break;
    }
  }

  /// Turn an execution report into the brief's example notifications.
  void _notifyExecution(ExecutionReport report) {
    if (report.result != ExecutionResultStatus.success) return;
    final title = _agentTitle(report.agentUsed);
    _notifications.show(
      title: title,
      body: report.summary,
      payload: 'report:${report.id}',
    );
  }

  String _agentTitle(String agentId) {
    switch (agentId) {
      case 'agent.coding':
        return 'Your Coding Agent prepared a solution draft.';
      case 'agent.email':
        return 'Your Email draft is ready for review.';
      case 'agent.study':
        return 'Study roadmap generated.';
      case 'agent.research':
        return 'Research summary completed.';
      case 'agent.document':
        return 'Your document draft is ready.';
      case 'agent.messaging':
        return 'Your message is drafted and ready to send.';
      case 'agent.planner':
        return 'Your day plan is ready.';
      default:
        return 'Agent execution completed.';
    }
  }
}
