import '../../models/task.dart';
import '../ai_engine/task_pipeline.dart';
import '../executor/execution_engine.dart';
import '../executor/execution_report.dart';
import '../repository/ai_repository.dart';
import '../workflow/workflow.dart';
import '../workflow/workflow_runner.dart';
import 'execution_history.dart';

/// The Master Orchestrator coordinates the autonomous pipeline. It performs no
/// work itself: it sequences the existing engines —
///
///   understand (planner) → route+execute (engine, which routes to the agent)
///   → verify (inside the engine) → report → history/analytics → workflows.
///
/// Agents never talk to each other; everything flows through here and the
/// execution engine's router. This is the single entry point the observer and
/// queue call to "run" a task.
class MasterOrchestrator {
  final TaskUnderstandingPipeline _pipeline;
  final ExecutionEngine _engine;
  final ExecutionHistoryRepository _history;
  final WorkflowRunner _workflows;
  final AIRepository _ai;

  MasterOrchestrator({
    required TaskUnderstandingPipeline pipeline,
    required ExecutionEngine engine,
    required ExecutionHistoryRepository history,
    required WorkflowRunner workflows,
    required AIRepository ai,
  })  : _pipeline = pipeline,
        _engine = engine,
        _history = history,
        _workflows = workflows,
        _ai = ai;

  /// Run [task] end-to-end. Returns the execution report. Permission is
  /// enforced inside the engine — the orchestrator never bypasses it.
  Future<ExecutionReport> run(
    Task task, {
    bool userApproved = false,
    CompletionMethod method = CompletionMethod.aiAutomatic,
  }) async {
    // 1. Understand (Planner Agent stage) if not already analyzed.
    task.ai ??= await _pipeline.process(task);

    // 2. Route + execute + verify + report (engine handles all of these and
    //    the router picks the agent — no direct agent-to-agent calls).
    final report = await _engine.attempt(
      task,
      userApproved: userApproved,
      method: method,
    );

    // 3. Record rich history (provider + tokens + timing) for analytics.
    await _recordHistory(task, report);

    return report;
  }

  /// Fire any workflows registered for [trigger].
  Future<List<WorkflowRun>> fireWorkflows(
      WorkflowTrigger trigger, WorkflowContext ctx) {
    return _workflows.fire(trigger, ctx);
  }

  Future<void> _recordHistory(Task task, ExecutionReport report) async {
    await _history.append(ExecutionHistoryEntry(
      id: report.id,
      taskId: task.id ?? '',
      taskTitle: task.title,
      agentId: report.agentUsed,
      provider: _ai.providerName,
      input: task.title,
      output: report.output?.content.length != null &&
              report.output!.content.length > 200
          ? '${report.output!.content.substring(0, 200)}…'
          : (report.output?.content ?? report.summary),
      status: report.result.key,
      durationMs: report.durationMs,
      retries: report.retryCount,
      tokensUsed: null, // populated when the provider reports usage
      timestamp: report.executionTime,
    ));
  }
}
