import '../planner/execution_plan.dart';
import 'base_agent.dart';

/// Shared mechanics for the current generation of agents.
///
/// Concrete agents only declare *domain knowledge* (their steps, their
/// simulated output, what they need). All lifecycle plumbing lives here
/// exactly once. When a real LLM/integration-backed agent arrives it can
/// extend [BaseAgent] directly and bypass this class entirely.
abstract class SimulatedAgent extends BaseAgent {
  SimulatedAgent({this.latency = const Duration(milliseconds: 250)});

  /// Simulated work time; injectable so tests run instantly.
  final Duration latency;

  // ---- Domain hooks each agent fills in -------------------------------

  /// What this agent needs to do its job well.
  List<String> get requirements;

  /// The domain-specific middle of the plan (prep/verify/report steps are
  /// appended automatically).
  List<PlanStep> domainSteps(AgentTaskInput task);

  /// Structured mock output of a successful execution.
  Map<String, dynamic> simulateOutput(AgentTaskInput task);

  /// Why autonomous execution is unavailable (for agents that need
  /// integrations that are not connected in this build).
  String get autoExecutionBlockReason =>
      '$name requires an external integration that is not connected yet.';

  // ---- Shared lifecycle -----------------------------------------------

  @override
  Future<AgentAnalysis> analyzeTask(AgentTaskInput task) async {
    return AgentAnalysis(
      assessment:
          '$name assessed "${task.title}" as a ${category.name} task.',
      requirements: requirements,
      estimatedEffort: Duration(minutes: task.estimatedMinutes),
      confidence: 0.75,
    );
  }

  @override
  Future<ExecutionPlan> createExecutionPlan(
      AgentTaskInput task, AgentAnalysis analysis) async {
    final middle = domainSteps(task);
    var order = 0;
    final steps = <PlanStep>[
      PlanStep(
        order: order++,
        title: 'Prepare context',
        detail: 'Gather task details, deadline and prior history.',
        type: PlanStepType.preparation,
        estimatedMinutes: 2,
      ),
      ...middle.map((s) => PlanStep(
            order: order++,
            title: s.title,
            detail: s.detail,
            type: s.type,
            estimatedMinutes: s.estimatedMinutes,
          )),
      PlanStep(
        order: order++,
        title: 'Verify result',
        detail: 'Confirm the outcome matches the task goal.',
        type: PlanStepType.verification,
        estimatedMinutes: 2,
      ),
      PlanStep(
        order: order++,
        title: 'Report back',
        detail: 'Write an execution report and update memory.',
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
    return supportsAutoExecution
        ? const CapabilityCheck.allowed('Simulation ready.')
        : CapabilityCheck.blocked(autoExecutionBlockReason);
  }

  @override
  Future<ExecutionOutcome> execute(
      AgentTaskInput task, ExecutionPlan plan) async {
    final startedAt = DateTime.now();
    if (latency > Duration.zero) {
      await Future<void>.delayed(latency);
    }
    return ExecutionOutcome(
      success: true,
      output: {
        ...simulateOutput(task),
        'simulated': true,
        'agent': id,
      },
      startedAt: startedAt,
      finishedAt: DateTime.now(),
    );
  }

  @override
  Future<VerificationResult> verify(
      AgentTaskInput task, ExecutionOutcome outcome) async {
    final passed = outcome.success && outcome.output.isNotEmpty;
    return VerificationResult(
      passed: passed,
      notes: passed
          ? 'Output present and structurally valid.'
          : 'Execution produced no usable output.',
    );
  }

  @override
  String generateSummary(AgentTaskInput task, ExecutionOutcome outcome,
      VerificationResult verification) {
    if (!outcome.success) {
      return '$name could not complete "${task.title}": '
          '${outcome.error ?? 'unknown error'}';
    }
    final highlight = simulatedHighlight(task, outcome);
    return '$name handled "${task.title}". $highlight '
        '(verified: ${verification.passed ? 'yes' : 'no'})';
  }

  /// One human-readable line about the result; agents may override.
  String simulatedHighlight(AgentTaskInput task, ExecutionOutcome outcome) =>
      'Result recorded.';
}
