import 'workflow.dart';

/// Registers workflows and runs the ones matching a trigger.
///
/// Adding a future workflow is a one-liner: `register(myWorkflow)`. The runner
/// executes steps in order, stops a run if a step fails (unless configured
/// otherwise), and returns a [WorkflowRun] record. Steps never call each
/// other — they only see the shared context bag.
class WorkflowRunner {
  final List<Workflow> _workflows = [];
  final void Function(WorkflowRun run)? onRun;
  final bool stopOnFailure;

  WorkflowRunner({this.onRun, this.stopOnFailure = true});

  void register(Workflow workflow) => _workflows.add(workflow);
  void registerAll(Iterable<Workflow> workflows) =>
      _workflows.addAll(workflows);

  List<Workflow> get workflows => List.unmodifiable(_workflows);

  /// Run every workflow registered for [trigger] whose guard passes.
  Future<List<WorkflowRun>> fire(
      WorkflowTrigger trigger, WorkflowContext ctx) async {
    final runs = <WorkflowRun>[];
    for (final wf in _workflows.where((w) => w.trigger == trigger)) {
      if (wf.guard != null && !wf.guard!(ctx)) continue;
      runs.add(await _run(wf, ctx));
    }
    return runs;
  }

  Future<WorkflowRun> _run(Workflow wf, WorkflowContext ctx) async {
    final startedAt = DateTime.now();
    final results = <StepResult>[];
    var success = true;

    for (final step in wf.steps) {
      try {
        final result = await step.run(ctx);
        results.add(result);
        if (!result.success) {
          success = false;
          if (stopOnFailure) break;
        }
      } catch (e) {
        results.add(StepResult.fail('${step.name} threw: ${e.runtimeType}'));
        success = false;
        if (stopOnFailure) break;
      }
    }

    final run = WorkflowRun(
      workflowId: wf.id,
      workflowName: wf.name,
      startedAt: startedAt,
      finishedAt: DateTime.now(),
      results: results,
      success: success,
    );
    onRun?.call(run);
    return run;
  }
}
