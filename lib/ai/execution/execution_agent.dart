import '../agents/base_agent.dart';
import '../planner/execution_plan.dart';
import '../repository/ai_repository.dart';
import 'device/device_actions.dart';
import 'execution_output.dart';
import 'output/output_exporter.dart';

/// The services every executor agent is given (dependency injection). Grouped
/// so concrete agents take one object rather than a long constructor.
class AgentServices {
  final AIRepository ai;
  final DeviceActions device;
  final OutputExporter exporter;

  const AgentServices({
    required this.ai,
    required this.device,
    required this.exporter,
  });
}

/// The richer result an executor produces: an [ExecutionOutput] artifact plus
/// whether a real-world action still needs the user's confirmation.
class AgentExecutionResult {
  final ExecutionOutput output;

  /// True when a real device action was opened and the user must confirm the
  /// real-world completion (e.g. "I sent the message").
  final bool needsUserConfirmation;
  final String summary;
  final List<String> deviceNotes;

  const AgentExecutionResult({
    required this.output,
    this.needsUserConfirmation = false,
    required this.summary,
    this.deviceNotes = const [],
  });
}

/// Base class for Phase-4 executor agents. Extends [BaseAgent] so the router,
/// execution engine, reminder engine and reports keep working unchanged, and
/// adds the Phase-4 lifecycle: prepare() and optional rollback(), plus real
/// output generation via the injected [AIRepository] and device services.
///
/// Concrete agents implement only their domain: metadata, how to generate
/// their output, and any device action. All shared plumbing lives here once.
abstract class ExecutionAgent extends BaseAgent {
  final AgentServices services;

  ExecutionAgent(this.services);

  // ---- domain hooks concrete agents implement ------------------------

  /// Human-readable capabilities (for the dashboard).
  List<String> get capabilities;

  /// The middle steps of this agent's plan (prep/verify/report are added).
  List<PlanStep> planSteps(AgentTaskInput task);

  /// Produce the real artifact. This is where LLM generation happens; agents
  /// should fall back to a sensible template if generation fails.
  Future<AgentExecutionResult> produce(AgentTaskInput task);

  // ---- Phase-4 lifecycle additions ------------------------------------

  /// Gather/normalize inputs before execution. Default is a no-op; agents
  /// override when they need setup (e.g. resolve a recipient).
  Future<void> prepare(AgentTaskInput task) async {}

  /// Undo side effects of a failed/cancelled execution. Optional — most
  /// agents produce drafts (nothing to undo), so the default is a no-op.
  Future<void> rollback(AgentTaskInput task) async {}

  /// Generate a report artifact for verification/audit.
  ExecutionOutput buildReport(AgentTaskInput task, AgentExecutionResult r) =>
      ExecutionOutput(
        title: '$name report — ${task.title}',
        format: OutputFormat.markdown,
        content: '# $name report\n\n'
            '**Task:** ${task.title}\n\n'
            '**Summary:** ${r.summary}\n\n'
            '${r.deviceNotes.isEmpty ? '' : '**Device:** ${r.deviceNotes.join('; ')}\n\n'}'
            '**Needs confirmation:** ${r.needsUserConfirmation ? 'yes' : 'no'}',
      );

  // ---- BaseAgent lifecycle (shared implementation) --------------------

  @override
  Future<AgentAnalysis> analyzeTask(AgentTaskInput task) async =>
      AgentAnalysis(
        assessment: '$name will handle "${task.title}".',
        requirements: capabilities,
        estimatedEffort: Duration(minutes: task.estimatedMinutes),
        confidence: 0.8,
      );

  @override
  Future<ExecutionPlan> createExecutionPlan(
      AgentTaskInput task, AgentAnalysis analysis) async {
    var order = 0;
    final steps = <PlanStep>[
      PlanStep(
        order: order++,
        title: 'Prepare',
        detail: 'Gather task context and inputs.',
        type: PlanStepType.preparation,
        estimatedMinutes: 1,
      ),
      ...planSteps(task).map((s) => PlanStep(
            order: order++,
            title: s.title,
            detail: s.detail,
            type: s.type,
            estimatedMinutes: s.estimatedMinutes,
          )),
      PlanStep(
        order: order++,
        title: 'Verify & report',
        detail: 'Validate the output and record a report.',
        type: PlanStepType.report,
        estimatedMinutes: 1,
      ),
    ];
    return ExecutionPlan(
      agentId: id,
      steps: steps,
      requiresApproval: !supportsAutoExecution,
    );
  }

  @override
  Future<CapabilityCheck> canExecute(AgentTaskInput task) async {
    // Executor agents can always produce a draft/output; anything requiring a
    // real send is deferred to user confirmation, never blocked.
    return const CapabilityCheck.allowed('Ready to generate output.');
  }

  @override
  Future<ExecutionOutcome> execute(
      AgentTaskInput task, ExecutionPlan plan) async {
    final startedAt = DateTime.now();
    try {
      await prepare(task);
      final result = await produce(task);
      return ExecutionOutcome(
        success: true,
        output: {
          'output': result.output.toMap(),
          'needsUserConfirmation': result.needsUserConfirmation,
          'summary': result.summary,
          'deviceNotes': result.deviceNotes,
          'agent': id,
        },
        startedAt: startedAt,
        finishedAt: DateTime.now(),
      );
    } catch (e) {
      // Best-effort rollback, then surface a failure the engine can retry.
      try {
        await rollback(task);
      } catch (_) {}
      return ExecutionOutcome(
        success: false,
        output: const {},
        error: 'Execution error: ${e.runtimeType}',
        startedAt: startedAt,
        finishedAt: DateTime.now(),
      );
    }
  }

  @override
  Future<VerificationResult> verify(
      AgentTaskInput task, ExecutionOutcome outcome) async {
    final outputMap = outcome.output['output'];
    final hasContent = outputMap is Map &&
        (outputMap['content']?.toString().isNotEmpty ?? false);
    return VerificationResult(
      passed: outcome.success && hasContent,
      notes: hasContent
          ? 'Output artifact present and non-empty.'
          : 'No usable output produced.',
    );
  }

  @override
  String generateSummary(AgentTaskInput task, ExecutionOutcome outcome,
      VerificationResult verification) {
    if (!outcome.success) {
      return '$name could not complete "${task.title}": '
          '${outcome.error ?? 'unknown error'}';
    }
    final summary = outcome.output['summary']?.toString() ??
        '$name produced an output for "${task.title}".';
    final needsConfirm = outcome.output['needsUserConfirmation'] == true;
    return needsConfirm ? '$summary (awaiting your confirmation)' : summary;
  }
}
