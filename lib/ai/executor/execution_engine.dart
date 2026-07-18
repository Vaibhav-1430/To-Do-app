import '../../models/task.dart';
import '../agent_router/agent_registry.dart';
import '../agents/base_agent.dart';
import '../ai_engine/ai_events.dart';
import '../ai_engine/ai_types.dart';
import '../execution/execution_output.dart';
import '../memory/ai_memory_service.dart';
import '../permissions/permission_policy.dart';
import 'ai_task_store.dart';
import 'execution_report.dart';

/// Executes tasks through their assigned agents.
///
/// Responsibilities: check permissions → resolve agent → run with retries →
/// verify → build a structured report → persist → feed memory → emit events.
/// It never bypasses [PermissionPolicy].
class ExecutionEngine {
  final AgentRegistry _registry;
  final PermissionPolicy _policy;
  final AiTaskStore _store;
  final AiMemoryService _memory;
  final void Function(AiEvent event)? _emit;
  final int maxRetries;
  final Duration retryDelay;
  final Future<void> Function(Duration) _wait;
  final String fallbackAgentId;

  ExecutionEngine({
    required AgentRegistry registry,
    required PermissionPolicy policy,
    required AiTaskStore store,
    required AiMemoryService memory,
    void Function(AiEvent event)? emit,
    this.maxRetries = 2,
    this.retryDelay = const Duration(seconds: 2),
    Future<void> Function(Duration)? wait,
    this.fallbackAgentId = 'agent.planner',
  })  : _registry = registry,
        _policy = policy,
        _store = store,
        _memory = memory,
        _emit = emit,
        _wait = wait ?? Future<void>.delayed;

  /// Attempt to execute [task]. Requires task.ai to be populated
  /// (the pipeline runs at creation; callers ensure it exists).
  Future<ExecutionReport> attempt(
    Task task, {
    bool userApproved = false,
    CompletionMethod method = CompletionMethod.aiAutomatic,
  }) async {
    final meta = task.ai;
    if (meta == null) {
      return _finish(
        task,
        _report(task, 'unassigned', ExecutionResultStatus.blocked,
            'Task has no AI metadata yet.', method,
            errors: const ['Pipeline has not analyzed this task.']),
        AiTaskStatus.unanalyzed,
      );
    }

    // 1. Permission gate — the only door into execution.
    final decision = _policy.evaluate(task.executionPermission,
        userApproved: userApproved);

    if (decision.verdict == PermissionVerdict.denied) {
      return _finish(
        task,
        _report(task, meta.agentId, ExecutionResultStatus.denied,
            decision.reason, method),
        AiTaskStatus.skipped,
      );
    }

    final agent = _registry.byId(meta.agentId) ??
        _registry.byId(fallbackAgentId) ??
        _registry.all.first;

    if (decision.verdict == PermissionVerdict.needsApproval) {
      meta.status = AiTaskStatus.awaitingApproval;
      await _store.saveTaskAi(task);
      _emit?.call(ApprovalRequested(
        taskId: task.id ?? '',
        taskTitle: task.title,
        agentName: agent.name,
        rationale: decision.reason,
      ));
      return _finish(
        task,
        _report(task, meta.agentId, ExecutionResultStatus.awaitingApproval,
            '${agent.name} is ready and waiting for your approval.', method),
        AiTaskStatus.awaitingApproval,
        persistMeta: false, // already persisted above
      );
    }

    // 2. Capability gate.
    final input = AgentTaskInput.fromTask(task);
    final capability = await agent.canExecute(input);
    if (!capability.allowed) {
      return _finish(
        task,
        _report(task, agent.id, ExecutionResultStatus.blocked,
            capability.reason, method),
        AiTaskStatus.skipped,
      );
    }

    // 3. Execute with retries.
    meta.status = AiTaskStatus.executing;
    final plan = meta.plan ??
        await agent.createExecutionPlan(input, await agent.analyzeTask(input));

    final started = DateTime.now();
    final errors = <String>[];
    var retries = 0;

    for (var attemptNo = 0; attemptNo <= maxRetries; attemptNo++) {
      retries = attemptNo;
      try {
        final outcome = await agent.execute(input, plan);
        if (outcome.success) {
          final verification = await agent.verify(input, outcome);
          final summary = agent.generateSummary(input, outcome, verification);
          return _finish(
            task,
            _report(task, agent.id, ExecutionResultStatus.success, summary,
                method,
                errors: errors,
                retryCount: retries,
                durationMs:
                    DateTime.now().difference(started).inMilliseconds,
                startedAt: outcome.startedAt,
                finishedAt: outcome.finishedAt,
                output: _extractOutput(outcome),
                userConfirmed:
                    outcome.output['needsUserConfirmation'] != true),
            AiTaskStatus.executed,
          );
        }
        errors.add(outcome.error ?? 'Execution returned no result.');
      } catch (e) {
        errors.add(e.toString());
      }
      if (attemptNo < maxRetries) {
        await _wait(retryDelay * (attemptNo + 1));
      }
    }

    final failReport = _report(
      task,
      agent.id,
      ExecutionResultStatus.failed,
      '${agent.name} failed after ${retries + 1} attempt(s).',
      method,
      errors: errors,
      retryCount: retries,
      durationMs: DateTime.now().difference(started).inMilliseconds,
    );
    return _finish(task, failReport, AiTaskStatus.failed);
  }

  // ---- helpers ---------------------------------------------------------

  ExecutionReport _report(
    Task task,
    String agentId,
    ExecutionResultStatus result,
    String summary,
    CompletionMethod method, {
    List<String> errors = const [],
    int retryCount = 0,
    int durationMs = 0,
    DateTime? startedAt,
    DateTime? finishedAt,
    ExecutionOutput? output,
    bool userConfirmed = false,
  }) {
    final now = DateTime.now();
    return ExecutionReport(
      id: 'rep_${now.millisecondsSinceEpoch}_${task.id ?? 'na'}',
      taskId: task.id ?? '',
      agentUsed: agentId,
      executionTime: now,
      startedAt: startedAt,
      finishedAt: finishedAt,
      durationMs: durationMs,
      result: result,
      summary: summary,
      errors: errors,
      retryCount: retryCount,
      completionMethod: method,
      userConfirmation: userConfirmed,
      output: output,
    );
  }

  /// Pull the [ExecutionOutput] an executor agent placed in its outcome map.
  ExecutionOutput? _extractOutput(ExecutionOutcome outcome) {
    final raw = outcome.output['output'];
    if (raw is Map) {
      return ExecutionOutput.fromMap(Map<String, dynamic>.from(raw));
    }
    return null;
  }

  Future<ExecutionReport> _finish(
    Task task,
    ExecutionReport report,
    AiTaskStatus newStatus, {
    bool persistMeta = true,
  }) async {
    final meta = task.ai;
    if (meta != null) {
      meta.status = newStatus;
      meta.lastReportSummary = {
        'reportId': report.id,
        'result': report.result.key,
        'summary': report.summary,
        'at': report.executionTime.toIso8601String(),
      };
      if (persistMeta) await _store.saveTaskAi(task);
    }
    await _store.saveReport(report);
    await _memory.recordExecution(report);
    _emit?.call(ExecutionCompleted(report));
    return report;
  }
}
