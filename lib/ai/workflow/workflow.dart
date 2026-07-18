import '../../models/task.dart';

/// What kicks off a workflow.
enum WorkflowTrigger {
  taskCompleted,
  taskOverdue,
  taskCreated,
  dailyRollover,
}

extension WorkflowTriggerX on WorkflowTrigger {
  String get key => name;
}

/// Context passed to each step as a workflow runs.
class WorkflowContext {
  final Task? task;
  final DateTime now;

  /// Scratch space steps can read/write to pass data down the chain.
  final Map<String, dynamic> bag;

  WorkflowContext({this.task, DateTime? now, Map<String, dynamic>? bag})
      : now = now ?? DateTime.now(),
        bag = bag ?? {};
}

/// Result of running a single step.
class StepResult {
  final bool success;
  final String summary;
  const StepResult(this.success, this.summary);
  const StepResult.ok(this.summary) : success = true;
  const StepResult.fail(this.summary) : success = false;
}

/// One unit of work in a workflow. Steps are self-contained and communicate
/// only through the [WorkflowContext] bag — never by calling each other.
abstract class WorkflowStep {
  String get name;
  Future<StepResult> run(WorkflowContext ctx);
}

/// A named, ordered sequence of steps fired by a trigger.
class Workflow {
  final String id;
  final String name;
  final WorkflowTrigger trigger;
  final List<WorkflowStep> steps;

  /// Optional guard so a workflow only runs for matching tasks.
  final bool Function(WorkflowContext ctx)? guard;

  const Workflow({
    required this.id,
    required this.name,
    required this.trigger,
    required this.steps,
    this.guard,
  });
}

/// The record of a completed workflow run (for history/analytics).
class WorkflowRun {
  final String workflowId;
  final String workflowName;
  final DateTime startedAt;
  final DateTime finishedAt;
  final List<StepResult> results;
  final bool success;

  const WorkflowRun({
    required this.workflowId,
    required this.workflowName,
    required this.startedAt,
    required this.finishedAt,
    required this.results,
    required this.success,
  });
}
