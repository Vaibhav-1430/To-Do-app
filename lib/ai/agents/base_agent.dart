import '../../models/task.dart';
import '../ai_engine/ai_types.dart';
import '../ai_engine/task_analyzer.dart';
import '../planner/execution_plan.dart';

/// Immutable view of a task handed to agents. Agents never see the mutable
/// app model, which keeps them portable to a backend runtime.
class AgentTaskInput {
  final String? taskId;
  final String title;
  final String description;
  final DateTime dueDate;
  final List<String> tags;
  final int estimatedMinutes;
  final TaskAnalysis? analysis;

  const AgentTaskInput({
    required this.taskId,
    required this.title,
    required this.description,
    required this.dueDate,
    required this.tags,
    required this.estimatedMinutes,
    this.analysis,
  });

  factory AgentTaskInput.fromTask(Task task, {TaskAnalysis? analysis}) =>
      AgentTaskInput(
        taskId: task.id,
        title: task.title,
        description: task.description,
        dueDate: task.dateTime,
        tags: List.of(task.tags),
        estimatedMinutes: task.estimatedMinutes,
        analysis: analysis,
      );

  List<String> get entities => analysis?.entities ?? const [];
}

/// The agent's own read on a task before planning.
class AgentAnalysis {
  final String assessment;
  final List<String> requirements;
  final Duration estimatedEffort;
  final double confidence;

  const AgentAnalysis({
    required this.assessment,
    required this.requirements,
    required this.estimatedEffort,
    required this.confidence,
  });
}

/// Whether the agent is currently able to execute.
class CapabilityCheck {
  final bool allowed;
  final String reason;
  const CapabilityCheck.allowed([this.reason = 'Ready']) : allowed = true;
  const CapabilityCheck.blocked(this.reason) : allowed = false;
}

/// Result of one execution attempt.
class ExecutionOutcome {
  final bool success;
  final Map<String, dynamic> output;
  final String? error;
  final DateTime startedAt;
  final DateTime finishedAt;

  const ExecutionOutcome({
    required this.success,
    required this.output,
    this.error,
    required this.startedAt,
    required this.finishedAt,
  });

  Duration get duration => finishedAt.difference(startedAt);
}

class VerificationResult {
  final bool passed;
  final String notes;
  const VerificationResult({required this.passed, required this.notes});
}

/// Contract every HoneyDo agent must fulfil.
///
/// The system supports unlimited future agents: implement this class,
/// register the instance in the [AgentRegistry], and the router, planner,
/// execution engine, reminder engine and reports all work with it
/// automatically — no other code changes.
abstract class BaseAgent {
  String get id;
  String get name;
  TaskCategory get category;
  String get description;

  /// Whether this build of the agent can act autonomously. Agents that
  /// would need external integrations (send an email, place an order)
  /// report false until those integrations exist.
  bool get supportsAutoExecution;

  Future<AgentAnalysis> analyzeTask(AgentTaskInput task);

  Future<ExecutionPlan> createExecutionPlan(
      AgentTaskInput task, AgentAnalysis analysis);

  Future<CapabilityCheck> canExecute(AgentTaskInput task);

  Future<ExecutionOutcome> execute(AgentTaskInput task, ExecutionPlan plan);

  Future<VerificationResult> verify(
      AgentTaskInput task, ExecutionOutcome outcome);

  String generateSummary(AgentTaskInput task, ExecutionOutcome outcome,
      VerificationResult verification);
}
