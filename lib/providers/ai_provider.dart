import 'dart:async';

import 'package:flutter/foundation.dart';

import '../ai/ai_core.dart';
import '../ai/ai_engine/ai_events.dart';
import '../ai/ai_engine/ai_types.dart';
import '../ai/executor/execution_report.dart';
import '../ai/memory/ai_memory.dart';
import '../models/task.dart';

/// A pending human-in-the-loop approval.
class ApprovalRequest {
  final String taskId;
  final String taskTitle;
  final String agentName;
  final String rationale;
  final DateTime requestedAt;

  const ApprovalRequest({
    required this.taskId,
    required this.taskTitle,
    required this.agentName,
    required this.rationale,
    required this.requestedAt,
  });
}

/// UI-facing AI state. Bridges [AiCore] events into ChangeNotifier state —
/// the AI module itself never knows the UI exists.
///
/// State separation:
///  - Task state        → TaskProvider
///  - AI/pipeline state → this class (analysis, approvals, reports, memory)
///  - Reminder state    → task metadata, ticked from here
class AiProvider with ChangeNotifier {
  StreamSubscription<AiEvent>? _sub;
  Timer? _ticker;
  List<Task> Function()? _taskSource;
  bool _tickRunning = false;

  final Map<String, ApprovalRequest> _pendingApprovals = {};
  final List<ExecutionReport> _recentReports = [];
  final List<ReminderFired> _recentReminders = [];

  List<ApprovalRequest> get pendingApprovals =>
      List.unmodifiable(_pendingApprovals.values);
  List<ExecutionReport> get recentReports =>
      List.unmodifiable(_recentReports);
  List<ReminderFired> get recentReminders =>
      List.unmodifiable(_recentReminders);
  AiMemorySnapshot get memory => AiCore.instance.memory.snapshot;

  AiProvider() {
    _sub = AiCore.instance.events.listen(_onEvent);
    unawaited(AiCore.instance.memory.warmUp());
  }

  /// Called by the provider graph so the reminder ticker can see tasks
  /// without this class depending on TaskProvider directly.
  void bindTaskSource(List<Task> Function() source) {
    _taskSource = source;
    _ticker ??= Timer.periodic(const Duration(minutes: 1), (_) => _tick());
  }

  Future<void> _tick() async {
    if (_tickRunning) return;
    final tasks = _taskSource?.call();
    if (tasks == null || tasks.isEmpty) return;
    _tickRunning = true;
    try {
      await AiCore.instance.reminders.tick(tasks);
    } finally {
      _tickRunning = false;
    }
  }

  void _onEvent(AiEvent event) {
    switch (event) {
      case ApprovalRequested e:
        _pendingApprovals[e.taskId] = ApprovalRequest(
          taskId: e.taskId,
          taskTitle: e.taskTitle,
          agentName: e.agentName,
          rationale: e.rationale,
          requestedAt: e.at,
        );
      case ExecutionCompleted e:
        _recentReports.insert(0, e.report);
        if (_recentReports.length > 50) _recentReports.removeLast();
        if (e.report.result != ExecutionResultStatus.awaitingApproval) {
          _pendingApprovals.remove(e.report.taskId);
        }
      case ReminderFired e:
        _recentReminders.insert(0, e);
        if (_recentReminders.length > 20) _recentReminders.removeLast();
      case TaskAnalyzed():
      case MemoryUpdated():
        break; // Snapshot is read directly off the service.
    }
    notifyListeners();
  }

  /// User approved an execution that was waiting on them.
  Future<void> approve(String taskId) async {
    final task = _findTask(taskId);
    _pendingApprovals.remove(taskId);
    notifyListeners();
    if (task == null) return;
    await AiCore.instance.engine.attempt(
      task,
      userApproved: true,
      method: CompletionMethod.aiWithApproval,
    );
  }

  /// User declined — mark the task's AI as skipped.
  Future<void> decline(String taskId) async {
    final task = _findTask(taskId);
    _pendingApprovals.remove(taskId);
    notifyListeners();
    if (task?.ai == null) return;
    task!.ai!.status = AiTaskStatus.skipped;
    await AiCore.instance.taskStore.saveTaskAi(task);
  }

  Task? _findTask(String taskId) {
    final tasks = _taskSource?.call() ?? const <Task>[];
    for (final t in tasks) {
      if (t.id == taskId) return t;
    }
    return null;
  }

  @override
  void dispose() {
    _sub?.cancel();
    _ticker?.cancel();
    super.dispose();
  }
}
