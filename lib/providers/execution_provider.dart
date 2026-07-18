import 'dart:async';

import 'package:flutter/foundation.dart';

import '../ai/ai_core.dart';
import '../ai/ai_engine/ai_events.dart';
import '../ai/executor/execution_report.dart';
import '../models/task.dart';

/// A live view of an agent that is currently executing.
class ActiveExecution {
  final String taskId;
  final String taskTitle;
  final String agentName;
  final DateTime startedAt;
  const ActiveExecution({
    required this.taskId,
    required this.taskTitle,
    required this.agentName,
    required this.startedAt,
  });
}

/// State for the Execution Center. Subscribes to [AiCore] events and keeps
/// categorized lists of executions + reports. Pure state — no execution
/// logic lives here; it observes and relays.
class ExecutionProvider with ChangeNotifier {
  StreamSubscription<AiEvent>? _sub;

  final List<ExecutionReport> _reports = [];
  final Map<String, ActiveExecution> _active = {};
  final List<ActiveExecution> _queue = [];

  ExecutionProvider() {
    _sub = AiCore.instance.events.listen(_onEvent);
  }

  // ---- categorized views for the dashboard ---------------------------

  List<ExecutionReport> get allReports => List.unmodifiable(_reports);
  List<ActiveExecution> get active => _active.values.toList();
  List<ActiveExecution> get queue => List.unmodifiable(_queue);

  List<ExecutionReport> get recent => _reports.take(20).toList();

  List<ExecutionReport> get completed => _reports
      .where((r) => r.result == ExecutionResultStatus.success)
      .toList();

  List<ExecutionReport> get failed =>
      _reports.where((r) => r.result == ExecutionResultStatus.failed).toList();

  List<ExecutionReport> get awaitingConfirmation => _reports
      .where((r) =>
          r.result == ExecutionResultStatus.success &&
          r.output != null &&
          !r.userConfirmation)
      .toList();

  int get successCount => completed.length;
  int get failureCount => failed.length;

  /// Which agent ids have run at least once (for the "Active Agents" panel).
  List<String> get agentsUsed =>
      _reports.map((r) => r.agentUsed).toSet().toList();

  // ---- actions -------------------------------------------------------

  /// User confirms the real-world action completed (e.g. "I sent it").
  Future<void> confirm(String reportId) async {
    final idx = _reports.indexWhere((r) => r.id == reportId);
    if (idx == -1) return;
    _reports[idx] = _reports[idx].copyWith(userConfirmation: true);
    notifyListeners();
    // Persist the confirmation.
    await AiCore.instance.taskStore.saveReport(_reports[idx]);
  }

  /// Manually run an agent for a task now (respecting permissions, with
  /// approval treated as granted for this explicit user-initiated action).
  Future<void> runNow(Task task) async {
    if (task.ai == null) {
      await AiCore.instance.understand(task);
    }
    _queue.add(ActiveExecution(
      taskId: task.id ?? '',
      taskTitle: task.title,
      agentName: task.ai?.agentName ?? 'Agent',
      startedAt: DateTime.now(),
    ));
    notifyListeners();
    await AiCore.instance.engine.attempt(
      task,
      userApproved: true,
      method: CompletionMethod.aiWithApproval,
    );
  }

  void _onEvent(AiEvent event) {
    switch (event) {
      case ApprovalRequested e:
        _queue.add(ActiveExecution(
          taskId: e.taskId,
          taskTitle: e.taskTitle,
          agentName: e.agentName,
          startedAt: e.at,
        ));
      case ExecutionCompleted e:
        _reports.insert(0, e.report);
        if (_reports.length > 100) _reports.removeLast();
        _active.remove(e.report.taskId);
        _queue.removeWhere((q) => q.taskId == e.report.taskId);
      case TaskAnalyzed():
      case ReminderFired():
      case MemoryUpdated():
        break;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
